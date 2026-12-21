# Diglett

PicoClaw agent on Discord, backed by the llmkube router and the ToolHive `kube-ro`, `github-ro` and `prometheus` MCP servers.

## Discord bot setup

A channel webhook won't work: it can only post, not read. Diglett needs a bot.

1. Go to discord.com/developers/applications, click **New Application** and name it "Diglett".
2. On the **Bot** tab, click **Reset Token** and copy the token. It becomes `DISCORD_TOKEN`.
3. Still on **Bot**, enable the **Message Content Intent** and **Server Members Intent** under Privileged Gateway Intents. Leave **Requires OAuth2 Code Grant** off.
4. In **OAuth2 → URL Generator**, select only the `bot` scope, and the permissions View Channels, Send Messages and Read Message History. No redirect URI is needed. Open the generated URL and invite the bot to your server.
5. In Discord, turn on Developer Mode, right-click your own avatar and choose **Copy User ID**. It becomes `DISCORD_USER_ID`. The bot ignores everyone else.

## Secret

`app/secret.sops.yaml` needs two keys:

- `DISCORD_TOKEN`: the bot token, without a `Bot ` prefix.
- `DISCORD_USER_ID`: your own Discord user ID, quoted.

## How config works

`app/cm.sops.yaml` is a template, encrypted with sops. On every pod start an init container fills in `__DISCORD_USER_ID__` from the Secret and writes the result to `/data/.picoclaw/config.json` on the PVC. It does the same for `AGENT.md`, which holds Diglett's purpose, tool routing and memory rules, and copies it into the workspace, so instruction changes go through git. `memory/MEMORY.md` stays writable on the PVC. Diglett holds no GitHub credential: the ToolHive `github-ro` MCP server authenticates as a read-only GitHub App. The placeholders aren't written as `${...}` because Flux postBuild substitution would expand those. The Discord token reaches PicoClaw through `PICOCLAW_CHANNELS_DISCORD_TOKEN`. Reloader restarts the pod when the ConfigMap or Secret changes.

## Usage

- Diglett answers every message you send in a channel it can see (`mention_only` is off), and in DMs. To keep it to one channel, turn off **View Channels** on the Diglett role and allow it only in that channel's permissions.
- Commands are plain text messages starting with `!` or `/`, not Discord slash commands. `!` avoids Discord's slash-command picker.
  - `!list models` and `!switch model to <name>` change the model. Every model goes through the router. One that isn't loaded swaps onto the GPU on the first request, which can take a few minutes, so `request_timeout` is 900s.
  - `!clear` resets the conversation history.
- **Web search** uses the self-hosted SearXNG in the `searxng` namespace. Sogou and DuckDuckGo, which PicoClaw enables or falls back to by default, are turned off explicitly. `web_fetch` is off, so Diglett sees search snippets but doesn't open pages.
- **Cron**: ask things like "every weekday at 8am, check for failed pods and Flux errors and post a summary". Each job runs as a prompt through the agent and posts back to the channel it was created in. Shell-command jobs are blocked: `exec` is off and `allow_command` is false. A job that fires while another model holds the GPU swaps Muse back in.

## Smoke test

- "list pods in namespace toolhive" (kube-ro)
- "list the open pull requests in <repo>" (github-ro; the App must be installed on that repo)
- "what alerts are firing?" (prometheus)
