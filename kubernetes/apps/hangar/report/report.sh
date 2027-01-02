#!/usr/bin/env bash
set -euo pipefail

referenced=$(kubectl get models.inference.llmkube.dev -n "$MODEL_NAMESPACE" -o json | jq -c '
  [.items[].spec | (.source // ""), ((.files // [])[] | select(contains("://")))
   | sub("^hf://"; "") | sub("^https?://[^/]+/"; "")
   | select(test("^[^/]+/[^/]+"))
   | split("/")[0:2] | join("/") | sub("@.*$"; "") | ascii_downcase] | unique')

if [[ "$(jq length <<<"$referenced")" -eq 0 ]]; then
  echo "No Models found in $MODEL_NAMESPACE, refusing to report everything as unreferenced" >&2
  exit 1
fi

repos='[]'
cursor=''
while :; do
  page=$(printf 'header = "Authorization: Bearer %s"\n' "$HANGAR_TOKEN" |
    curl -fsS -m 60 -K - -G "$HANGAR_URL/api/hangar/v1/repos" \
      -d type=models -d limit=100 --data-urlencode "cursor=$cursor")
  repos=$(jq -c --argjson all "$repos" '$all + .items' <<<"$page")
  cursor=$(jq -r '.next_cursor // ""' <<<"$page")
  [[ -n "$cursor" ]] || break
done

if [[ "$(jq length <<<"$repos")" -eq 0 ]]; then
  echo "Hangar returned no repos, check HANGAR_TOKEN" >&2
  exit 1
fi

stale=$(jq -c --argjson ref "$referenced" --arg ignore "$IGNORE_REPOS" '
  ($ignore | ascii_downcase | [splits("[,\\s]+")]) as $skip
  | [.[] | (.id | ascii_downcase) as $id
     | select(($ref | index($id)) == null and ($skip | index($id)) == null)
     | {id, bytes: (.present_bytes // .lfs_bytes), created: .created_at[0:10]}]
  | sort_by(-.bytes)' <<<"$repos")

count=$(jq length <<<"$stale")
total=$(jq length <<<"$repos")
total_bytes=$(jq 'map(.present_bytes // .lfs_bytes) | add' <<<"$repos")
echo "$total repos in Hangar using $total_bytes bytes, $count not referenced by a Model"
jq -r '.[] | "\(.id)\t\(.bytes)\t\(.created)"' <<<"$stale"
[[ "$count" -gt 0 ]] || exit 0

payload=$(jq -c --argjson total "$total" --argjson total_bytes "$total_bytes" '
  def gib: . / 1073741824 * 10 | round / 10 | tostring + " GiB";
  {username: "Hangar", embeds: [{
    title: "Hangar: \(length) models not used by LLMKube",
    description: (
      "Unused: \(map(.bytes) | add | gib)\n"
      + "All \($total) models in S3: \($total_bytes | gib)\n\n"
      + (.[0:25] | map("- `\(.id)`: \(.bytes | gib), added \(.created)") | join("\n"))
      + (if length > 25 then "\n\nand \(length - 25) more" else "" end))}]}' <<<"$stale")

printf 'url = "%s"\n' "$DISCORD_WEBHOOK" |
  curl -fsS -m 30 -K - -H 'Content-Type: application/json' -d "$payload"
