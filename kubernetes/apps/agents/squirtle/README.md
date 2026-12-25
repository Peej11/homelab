# Squirtle

General-purpose assistant on Discord, built on [Hermes Agent](https://github.com/NousResearch/hermes-agent) and backed by Muse Glimmer through the llmkube router. It answers from general knowledge, searches the web through SearXNG and reads GitHub through the shared `github-ro` MCP server.

## Permissions

- **GitHub:** read-only, through `github-ro`. It can read what that GitHub App can read.
- **Web:** SearXNG search only. It sees snippets and can't open pages. Hermes' keyless fallback to third-party search providers is turned off.
- **Cluster:** none. `allow-mcp-github-ro-squirtle` admits it to `github-ro` only, not to `kube-ro` or `prometheus`.

## Setup

Discord bot, Secret and runtime are the same as [Smeargle](../smeargle/README.md#discord-bot-setup), with a bot named "Squirtle" and its own channel. `app/secret.sops.yaml` holds `DISCORD_BOT_TOKEN`, `DISCORD_ALLOWED_USERS` and `DISCORD_HOME_CHANNEL`. `app/cm.sops.yaml` holds `config.yaml` and `SOUL.md`.

It answers every message in every channel it can see (`discord.require_mention: false`), so allow it only in its own channel.

## Smoke test

- "What's the difference between a mutex and a semaphore?" (no tool call)
- "What's the latest Talos release?" (web search or github-ro, with a link)
- "List the open pull requests in Peej11/homelab" (github-ro)
- "Are any pods crashing?" (should refer you to Diglett)
