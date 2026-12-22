#!/usr/bin/env bash
set -uo pipefail

NAMESPACE="${NAMESPACE:-toolhive}"
TIMEOUT="${TIMEOUT:-20}"
SETTLE_SECONDS="${SETTLE_SECONDS:-180}"
ACCEPT='Accept: application/json, text/event-stream'
CT='Content-Type: application/json'

body() {
  sed -n 's/^data: //p; /^{/p' "$1"
}

has() {
  body "$1" | jq -se --arg id "$2" --arg key "$3" \
    'map(select((.id|tostring) == $id)) | length > 0 and all(.error == null and (.result | has($key)))' >/dev/null 2>&1
}

probe() {
  local url="$1" hdr out sid
  hdr=$(mktemp) out=$(mktemp)

  if ! curl -sS -m "$TIMEOUT" -o "$out" -D "$hdr" -H "$ACCEPT" -H "$CT" "$url" \
    -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"mcp-healer","version":"1"}}}'; then
    echo "unreachable"; rm -f "$hdr" "$out"; return 2
  fi
  if ! has "$out" 1 protocolVersion; then
    echo "initialize: $(body "$out" | head -c 300)"; rm -f "$hdr" "$out"; return 1
  fi
  sid=$(tr -d '\r' < "$hdr" | awk -F': ' 'tolower($1)=="mcp-session-id"{print $2}')

  curl -sS -m "$TIMEOUT" -o /dev/null -H "$ACCEPT" -H "$CT" ${sid:+-H "Mcp-Session-Id: $sid"} "$url" \
    -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' || true

  if ! curl -sS -m "$TIMEOUT" -o "$out" -H "$ACCEPT" -H "$CT" ${sid:+-H "Mcp-Session-Id: $sid"} "$url" \
    -d '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'; then
    echo "tools/list unreachable"; rm -f "$hdr" "$out"; return 2
  fi
  if ! has "$out" 2 tools; then
    echo "tools/list: $(body "$out" | head -c 300)"; rm -f "$hdr" "$out"; return 1
  fi

  if [[ -n "$sid" ]]; then
    curl -sS -m "$TIMEOUT" -o /dev/null -X DELETE -H "Mcp-Session-Id: $sid" "$url" || true
  fi
  rm -f "$hdr" "$out"
  return 0
}

settled() {
  local name="$1" now oldest
  now=$(date +%s)
  oldest=$(kubectl -n "$NAMESPACE" get pods -l "toolhive-name=$name" -o json | jq -r --argjson now "$now" --argjson min "$SETTLE_SECONDS" '
    if (.items | length) < 2 then "starting"
    elif any(.items[]; (.status.containerStatuses // []) | any(.ready | not)) then "not-ready"
    elif any(.items[]; ((.status.containerStatuses // [])[] | .state.running.startedAt // empty | fromdateiso8601) > ($now - $min)) then "recent"
    else "ok" end')
  [[ "$oldest" == "ok" ]] || { echo "$oldest"; return 1; }
}

heal() {
  local name="$1"
  echo "healing $name: restarting backend, then proxy"
  kubectl -n "$NAMESPACE" delete pod "$name-0" --wait=true --timeout=120s --ignore-not-found
  kubectl -n "$NAMESPACE" delete pod -l "app=mcpserver,toolhive-name=$name" --wait=true --timeout=120s
}

servers=$(kubectl -n "$NAMESPACE" get mcpservers.toolhive.stacklok.dev \
  -o jsonpath='{range .items[?(@.spec.transport=="stdio")]}{.metadata.name}{"\n"}{end}')

failed=0
for name in $servers; do
  url="http://mcp-$name-proxy.$NAMESPACE.svc.cluster.local:8080/mcp"
  if ! state=$(settled "$name"); then
    echo "skip $name: $state"
    continue
  fi
  msg=$(probe "$url")
  rc=$?
  case $rc in
    0) echo "ok $name" ;;
    2) echo "skip $name: $msg" ;;
    *) echo "broken $name: $msg"; heal "$name" || failed=1 ;;
  esac
done
exit $failed
