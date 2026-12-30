# Squirtle

General-purpose assistant on Discord, built on [Hermes Agent](https://github.com/NousResearch/hermes-agent) and backed by Muse Glimmer through the llmkube router. It answers from general knowledge, searches the web through SearXNG, reads GitHub through the shared `github-ro` MCP server, reads cluster state through the read-only `kube-ro` MCP server, reads GitHub Actions workflow runs and job logs through the read-only `gha-ro` MCP server, and looks up container image digests, tags and manifests through the read-only `ocireg-ro` MCP server. It opens pull requests against `Peej11/homelab` as the `peej-squirtle` GitHub App through its own `github-squirtle` MCP server.

## Permissions

- **GitHub:** read-only, through `github-ro`. It can read what that GitHub App can read.
- **Pull requests:** through `github-squirtle`, which authenticates as the `peej-squirtle` GitHub App (PRs show as `peej-squirtle[bot]`). Its tool allowlist covers reading files and PRs, creating branches, committing one file at a time and opening, editing and commenting on PRs. It has no merge or review tools, and the `Main - Require PR` ruleset blocks direct pushes to `main`. The App is installed on `Peej11/homelab` only, with Contents and Pull requests read/write.
- **Web:** SearXNG search only. It sees snippets and can't open pages. Hermes' keyless fallback to third-party search providers is turned off.
- **Cluster:** read-only, through `kube-ro`. It can get/list/watch cluster resources — the `kube-ro` ClusterRole is limited to `get`/`list`/`watch` and the server runs with `read_only = true`. `allow-mcp-kube-ro-squirtle` admits it to `kube-ro`, `allow-mcp-github-ro-squirtle` to `github-ro` and `allow-mcp-github-squirtle-clients` to `github-squirtle`. It is not admitted to `prometheus`.
- **Container registries:** read-only, through `ocireg-ro`. It can fetch image info, tags, manifests and configs from public registries — the server runs with no registry credentials. `get_referrer_content` is filtered out via `mcptoolconfig.yaml` because it loads whole image layers into memory before applying its size limit. `allow-mcp-ocireg-ro-squirtle` admits it to `ocireg-ro`.
- **GitHub Actions:** read-only, through `gha-ro`. It can list workflow runs and jobs, fetch run and job details, and read job logs. The server runs with `--read-only --toolsets=actions` and its tool allowlist is pinned to `actions_list`, `actions_get` and `get_job_logs` in `mcptoolconfig.yaml`. It authenticates with a fine-grained PAT scoped to Actions read-only on `Peej11/homelab`, which expires and needs rotating. `allow-mcp-gha-ro-squirtle` admits it to `gha-ro`.

## Setup

Discord bot, Secret and runtime are the same as [Smeargle](../smeargle/README.md#discord-bot-setup), with a bot named "Squirtle" and its own channel. `app/secret.sops.yaml` holds `DISCORD_BOT_TOKEN`, `DISCORD_ALLOWED_USERS` and `DISCORD_HOME_CHANNEL`. `app/cm.sops.yaml` holds `config.yaml` and `SOUL.md`.

It answers every message in every channel it can see (`discord.require_mention: false`), so allow it only in its own channel.

## Smoke test

- "What's the difference between a mutex and a semaphore?" (no tool call)
- "What's the latest Talos release?" (web search or github-ro, with a link)
- "List the open pull requests in Peej11/homelab" (github-ro)
- "Are any pods crashing?" (kube-ro)
- "What's the digest of ghcr.io/stackloklabs/ocireg-mcp/server:0.4.0?" (ocireg-ro)
- "Which jobs failed in the last workflow run?" (gha-ro)
- "Open a PR in Peej11/homelab that fixes a typo in kubernetes/apps/agents/squirtle/README.md" (github-squirtle, PR authored by Squirtle)
