# Machop

PicoClaw agent that acts as a personal trainer over Discord. It tracks the current training phase, logs reported workouts and body readings, and suggests when to push harder or ease off. It runs on the llmkube router. Its instructions are in `AGENT.md`, inside `app/cm.sops.yaml`.

Workouts come from Apple Health through [Worn](../../worn), read by the `worn-machop` MCP server ([worn-mcp](https://github.com/Peej11/worn-mcp)). Body readings and anything Worn doesn't have yet are reported in chat, and Machop keeps them in files under `state/` on its PVC.

## Permissions

- **Web:** SearXNG search only. Egress is HTTPS to the public internet for Discord (private ranges are blocked). Page fetching is disabled.
- **MCP:** `worn-machop` only, with two read-only tools, `recent_workouts` and `weekly_summary`. The server holds a Worn read-only token, which Worn refuses on every write endpoint.
- **Cluster and GitHub:** none.
- **Files:** its own workspace on the PVC, for `state/` and `memory/`.

## Discord bot setup

Same steps as [Diglett](../diglett/README.md#discord-bot-setup), with a bot named "Machop" and its own channel. `app/secret.sops.yaml` needs:

- `DISCORD_TOKEN`: the bot token.
- `DISCORD_USER_ID`: the Discord user ID allowed to use it.

## Worn token

[`toolhive/servers/worn-machop/secret.sops.yaml`](../../toolhive/servers/worn-machop/secret.sops.yaml) needs `WORN_TOKEN`: a read-only token from Worn's **Devices** page (**Create read-only token**). Revoking it there cuts Machop off from Worn immediately. The MCP image is private, so the pod pulls with `ghcr-pull`, which reflector mirrors from the `worn` namespace into `toolhive`.

## How config works

Same as Diglett. On every start, an init container renders `config.json` and `AGENT.md` from the template, filling in `__DISCORD_USER_ID__`. `memory/MEMORY.md` and `state/` stay writable on the PVC.
