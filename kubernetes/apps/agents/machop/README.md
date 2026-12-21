# Machop

PicoClaw agent that acts as a personal trainer over Discord. It tracks the current training phase, logs reported workouts and body readings, and suggests when to push harder or ease off. It runs on the llmkube router. Its instructions are in `AGENT.md`, inside `app/cm.sops.yaml`.

For now Machop has no data source: the user reports workouts and readings in chat, and Machop keeps them in files under `state/` on its PVC. The planned source is Apple Health through [Worn](../../worn), behind a read-only Worn MCP server.

## Permissions

- **Web:** SearXNG search only. Egress is HTTPS to the public internet for Discord (private ranges are blocked). Page fetching is disabled.
- **MCP, cluster and GitHub:** none.
- **Files:** its own workspace on the PVC, for `state/` and `memory/`.

## Discord bot setup

Same steps as [Diglett](../diglett/README.md#discord-bot-setup), with a bot named "Machop" and its own channel. `app/secret.sops.yaml` needs:

- `DISCORD_TOKEN`: the bot token.
- `DISCORD_USER_ID`: the Discord user ID allowed to use it.

## How config works

Same as Diglett. On every start, an init container renders `config.json` and `AGENT.md` from the template, filling in `__DISCORD_USER_ID__`. `memory/MEMORY.md` and `state/` stay writable on the PVC.
