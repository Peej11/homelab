# Smeargle

PicoClaw agent that reviews Renovate PRs and posts a verdict comment on each one. It runs on the llmkube router, its own ToolHive `github-smeargle` MCP server and the shared read-only `kube-ro` server. Its review instructions are in `AGENT.md`, inside `app/cm.sops.yaml`.

## Permissions

- **GitHub:** its own GitHub App, separate from Diglett's read-only one. The `github-smeargle` MCP server only exposes these tools: `list_pull_requests`, `search_pull_requests`, `pull_request_read`, `get_file_contents`, `get_commit`, `list_commits`, `list_releases`, `get_latest_release`, `get_release_by_tag`, `list_tags`, `add_issue_comment`, `update_issue_comment`. Only Smeargle can reach that server.
- **Cluster:** read-only through the shared `kube-ro` MCP server (no Secrets, no pod logs), allowed by its own NetworkPolicy so Smeargle can't reach the other read-only servers. **Web:** SearXNG search only, with `web_fetch` off.

## GitHub App setup

1. GitHub → Settings → Developer settings → GitHub Apps → **New GitHub App**. Name it "Smeargle" and turn off **Webhook**.
2. Repository permissions:
   - **Contents:** Read-only
   - **Pull requests:** Read-only
   - **Issues:** Read and write (PR conversation comments use the Issues API)
   - **Checks:** Read-only (GitHub Actions results)
   - **Commit statuses:** Read-only (Renovate's own statuses, such as `renovate/stability-days`)
   - **Metadata:** Read-only (required)
   - Leave everything else at No access.
3. Create it, generate a private key, and note the App ID.
4. **Install App** → only select repositories → `homelab`. The installation ID is the number at the end of the installation page URL.
5. Fill in `toolhive/servers/github-smeargle/secret.sops.yaml` with `GITHUB_APP_ID`, `GITHUB_APP_INSTALLATION_ID` and the PEM in `GITHUB_APP_PRIVATE_KEY`.

## Discord bot setup

Same steps as [Diglett](../diglett/README.md#discord-bot-setup), with a bot named "Smeargle". `app/secret.sops.yaml` needs `DISCORD_TOKEN` and `DISCORD_USER_ID`. Give it its own channel.

## How config works

Same as Diglett. On every start, an init container renders `config.json` and also copies `AGENT.md` into the workspace. That means edits to the review rules go in git, not in chat.

## Usage

- "review open Renovate PRs": reviews each one and comments.
- "review PR 1234": a single PR.
- Schedule it: "every day at 7am, review any Renovate PRs you haven't reviewed at their current head commit". It tracks what it has reviewed in `state/reviewed.md`.
- It will never approve, merge or close a PR.
