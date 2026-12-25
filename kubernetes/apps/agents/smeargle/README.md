# Smeargle

Reviews Renovate PRs and posts a verdict comment on each one, built on [Hermes Agent](https://github.com/NousResearch/hermes-agent) and backed by the llmkube router. It uses its own `github-smeargle` MCP server (comments post as `peej-smeargle[bot]` and drive the Smeargle Verdict action) and the shared read-only `kube-ro` server. Until 2026-12 it ran on PicoClaw; that version is kept in the gitignored `smeargle.tmp/` for reference.

## Discord bot setup

1. Go to discord.com/developers/applications, click **New Application** and name it "Smeargle".
2. On the **Bot** tab, click **Reset Token** and copy the token. It becomes `DISCORD_BOT_TOKEN`.
3. Still on **Bot**, enable the **Message Content Intent** and **Server Members Intent**. Leave **Requires OAuth2 Code Grant** off.
4. In **OAuth2 → URL Generator**, select the `bot` and `applications.commands` scopes, and the permissions View Channels, Send Messages, Send Messages in Threads, Create Public Threads and Read Message History. Open the URL and invite the bot.
5. With Developer Mode on, right-click your avatar and choose **Copy User ID**. It becomes `DISCORD_ALLOWED_USERS`. Everyone else is denied.

## Secret

`app/secret.sops.yaml` holds `DISCORD_BOT_TOKEN`, `DISCORD_ALLOWED_USERS` (your user ID) and `DISCORD_HOME_CHANNEL`, the channel cron results go to. To use your DM with the bot, DM it once, then right-click the DM in the sidebar and choose **Copy Channel ID**. They reach the agent as environment variables; nothing is written to `/opt/data/.env`.

## How it runs

- **Image:** the official `nousresearch/hermes-agent` image, pinned by digest. Its entrypoint starts s6-overlay as PID 1, which supervises the gateway. The container's command is `gateway run`.
- **User:** the pod runs as UID 10000, the image's `hermes` user, so the root-only steps of the image's startup (UID remapping, chowning the volume) are skipped. The root filesystem is read-only. `S6_READ_ONLY_ROOT=1` makes s6 keep its runtime state in `/run`, which is an in-memory emptyDir.
- **State:** everything Hermes keeps lives in `/opt/data` on the `smeargle-data` PVC: config, sessions, memories, skills and the SQLite `state.db`. The PVC is RWO on `rook-cephbp` (RBD), so SQLite sees a local filesystem and WAL locking works. With `Recreate` and one replica, only one pod ever opens it. VolSync backs it up daily using RBD snapshots and restores it automatically into a fresh PVC.
- **Config:** `app/cm.sops.yaml` (encrypted with sops) holds `config.yaml` and `SOUL.md`. An init container copies both into `/opt/data` on every start, filling in `__DISCORD_USER_ID__` in `SOUL.md` from the Secret, so changes go through git and anything set with `hermes config set` lasts only until the next restart. `SOUL.md` holds the review instructions, ported from the PicoClaw `AGENT.md`: MCP tool prefixes are `mcp__github__` and `mcp__kube_ro__`, and the state file is `/opt/data/state/reviewed.md`. The `terminal`, `browser`, `code_execution`, `connections`, `image_gen` and `tts` toolsets are disabled. It points the main model at Muse through the router, with a 128k context (Hermes refuses less than 64k), and sets SearXNG as the web search backend. Every auxiliary task (titles, compression, vision) defaults to the main model, so nothing goes to a cloud provider.
- **Health:** the API server is turned on, bound to the pod's loopback address, only so the probes can reach `/health` on port 8642. No Service exposes it.

## Usage

- In DMs it answers every message. In server channels it answers every message too (`discord.require_mention: false`), so limit which channels it can see with Discord permissions.
- Run CLI commands inside the pod with `kubectl -n agent-smeargle exec -it deploy/smeargle -- hermes <command>`, for example `hermes doctor`, `hermes memory status` or `hermes sessions list`.

## Scheduled review

Hermes Agent keeps cron jobs in `/opt/data/cron/jobs.json` on the PVC, not in git. Create the review job once:

```zsh
kubectl -n agent-smeargle exec -it deploy/smeargle -- hermes cron create "10 * * * *" --timezone America/Chicago --deliver discord 'Scheduled Renovate review for Peej11/homelab. List open PRs and keep only Renovate PRs as defined in your Scope. Skip any PR whose number and head SHA are already in /opt/data/state/reviewed.md. Review each remaining PR following your instructions, including posting or updating your PR comment, then record its number and head SHA in /opt/data/state/reviewed.md. If nothing needed review, respond with only [SILENT]. Otherwise start your reply with <@__DISCORD_USER_ID__>, then write one line per PR: verdict emoji, then a Markdown masked link whose text is "verdict text (e.g. Safe to merge) — #number package old → new" and whose URL is your comment URL, wrapped in <> so Discord does not embed it, followed by the one decisive reason. One line per PR overrides the 4-line limit.'
```

Replace `__DISCORD_USER_ID__` with your user ID before running it. `[SILENT]` suppresses delivery for a successful run with nothing to report; failed runs always deliver. Hermes has no per-turn tool-call limit by default (`agent.max_turns` is unlimited). List runs and their delivery outcome with `hermes cron runs`.
