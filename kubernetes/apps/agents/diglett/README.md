# Diglett

Read-only troubleshooting agent on Discord, built on [Hermes Agent](https://github.com/NousResearch/hermes-agent) and backed by the llmkube router and the ToolHive `kube-ro`, `github-ro` and `prometheus` MCP servers.

## Discord bot setup

A channel webhook won't work: it can only post, not read. Diglett needs a bot.

1. Go to discord.com/developers/applications, click **New Application** and name it "Diglett".
2. On the **Bot** tab, click **Reset Token** and copy the token. It becomes `DISCORD_TOKEN`.
3. Still on **Bot**, enable the **Message Content Intent** and **Server Members Intent** under Privileged Gateway Intents. Leave **Requires OAuth2 Code Grant** off.
4. In **OAuth2 → URL Generator**, select the `bot` and `applications.commands` scopes, and the permissions View Channels, Send Messages, Send Messages in Threads and Read Message History. No redirect URI is needed. Open the generated URL and invite the bot to your server.
5. In Discord, turn on Developer Mode, right-click your own avatar and choose **Copy User ID**. It becomes `DISCORD_USER_ID`. The bot ignores everyone else.

## Secret

`app/secret.sops.yaml` needs two keys:

- `DISCORD_TOKEN`: the bot token, without a `Bot ` prefix.
- `DISCORD_USER_ID`: your own Discord user ID, quoted.

`DISCORD_HOME_CHANNEL` is optional: the channel for proactive messages. The Deployment maps the two required keys to the names Hermes expects.

## How it runs

Same as [Smeargle](../smeargle/README.md#how-it-runs): UID 10000, read-only root, `config.yaml` and `SOUL.md` rendered from `app/cm.sops.yaml` on every start. State is on the `diglett-hermes-data` PVC (RBD, for SQLite). `SOUL.md` holds the purpose, tool routing and memory rules that were in PicoClaw's `AGENT.md`.

`diglett-data` is the old PicoClaw volume, kept for rollback.

## Usage

- It answers every message in a channel it can see, and in DMs. Limit its channels with Discord permissions.
- `/new` starts a fresh conversation. `/model` shows or switches the model. A switch lasts until the pod restarts.
- If Diglett says an MCP server isn't connected, restart it: `kubectl -n agent-diglett rollout restart deploy/diglett`.
- **Web search** uses SearXNG only. It sees snippets and can't open pages.
- **Cron:** create jobs that need the cluster from the CLI, so they get the MCP servers: `kubectl -n agent-diglett exec -it deploy/diglett -- hermes cron create "0 8 * * 1-5" '<prompt>' --timezone America/Chicago --deliver discord:<channel ID>`. A job Diglett creates itself in chat gets no MCP servers unless it names them.

## Smoke test

- "list pods in namespace toolhive" (kube-ro)
- "list the open pull requests in <repo>" (github-ro; the App must be installed on that repo)
- "what alerts are firing?" (prometheus)
