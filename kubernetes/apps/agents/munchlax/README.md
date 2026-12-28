# Munchlax

Hermes agent for the household: recipes, meal plans and shopping lists in [Mealie](../../mealie), and pantry, fridge and freezer stock in [Grocy](../../grocy), over Discord. It runs on the llmkube router and its own ToolHive MCP servers: `mealie-munchlax` ([timo-reymann/mealie-mcp-server](https://github.com/timo-reymann/mealie-mcp-server)) and `grocy-munchlax` ([miguelangel-nubla/mcp-grocy](https://github.com/miguelangel-nubla/mcp-grocy)), plus `fetch-munchlax` ([StacklokLabs/gofetch](https://github.com/StacklokLabs/gofetch)) for reading web pages. Its instructions are in `SOUL.md`, inside `app/cm.sops.yaml`.

## How it runs

- The official `nousresearch/hermes-agent` image, pinned by digest. The entrypoint starts s6-overlay as PID 1, which supervises the gateway (`gateway run`).
- The pod runs as UID 10000, with a read-only root filesystem. All Hermes state lives in `/opt/data`, on the `munchlax-hermes-data` PVC (RWO on `rook-cephbp`, so SQLite/WAL works). One replica, `Recreate` strategy.
- VolSync backs up `/opt/data` daily via RBD snapshots and auto-restores into a fresh PVC. The old PicoClaw `munchlax-data` VolSync is still present for rollback until the migration is verified.
- On every start, an init container copies `config.yaml` and `SOUL.md` from `app/cm.sops.yaml` into `/opt/data`, substituting `__DISCORD_USER_ID__` in `SOUL.md` from the secret. Config is rendered, not edited in the pod: `hermes config set` and `hermes memory setup` are overwritten on restart.
- The main model runs on the llmkube router with a 128k context window. Web search is SearXNG. Hermes' own page reader (`web_extract`) is left out: only the `search` toolset is enabled, and the keyless fallback to third-party providers is off. Pages are read through `fetch-munchlax` instead. Images sent in Discord go to the main model as pixels (`agent.image_input_mode: native`), so it sees the packaging as well as the text. The `vision_analyze` tool is pointed at the `glm-ocr` router backend through `auxiliary.vision`, and SOUL.md tells Munchlax to call it for receipts, recipe cards and other dense text. Other auxiliary tasks default to the main model.
- The API server is bound to the pod loopback only, for `/health` probes on port 8642. There is no Service and no HTTPRoute.
- Secrets come from `app/secret.sops.yaml` via `envFrom`: `DISCORD_BOT_TOKEN`, `DISCORD_ALLOWED_USERS`, `DISCORD_HOME_CHANNEL`. Nothing is written to `/opt/data/.env`.
- Discord toolsets: `clarify`, `cronjob`, `file`, `memory`, `search`, `session_search`, `skills`, `todo`, `vision`. Disabled: `terminal`, `browser`, `code_execution`, `connections`, `image_gen`, `tts`.
- Cron jobs live in `/opt/data/cron/jobs.json` on the PVC, not in git. Create them from Discord or with `kubectl -n agent-munchlax exec -it deploy/munchlax -- hermes cron create ...`.

## Permissions

- **Mealie:** a dedicated Mealie user, through the `mealie-munchlax` MCP server. Only Munchlax can reach that server, and only that server can reach Mealie besides the gateway. ToolHive exposes only the 30 tools in `toolhive/servers/mealie-munchlax/mcptoolconfig.yaml`:
  - read recipes, meal plans, shopping lists, foods, units, tags, categories and tools
  - create and change meal plans
  - add and update shopping list items, and add a recipe's ingredients to a list
  - create recipes, rate them, mark them as made

  It can't edit or delete existing recipes, delete anything else, or change categories, tags, foods or units.
- **Grocy:** a dedicated Grocy user, through the `grocy-munchlax` MCP server. Only Munchlax can reach that server. The server enables only the 18 tools in `toolhive/servers/grocy-munchlax/cm.yaml`:
  - read stock (all, by location, by product, expiring soon), products, product groups, locations and units
  - add, consume, open, move and correct stock, and undo its last change

  It can't create or delete products, locations or groups, and it has no Grocy recipe, meal plan, shopping list, chore or battery tools. Recipes and shopping lists stay in Mealie.
- **Web:** SearXNG search, plus `fetch` from the `fetch-munchlax` MCP server to read recipe pages. gofetch runs with `--ignore-robots-txt`, the way PicoClaw's `web_fetch` did, and doesn't render JavaScript. Only Munchlax can reach that server. The ToolHive namespace allows HTTP and HTTPS egress to the public internet only (private ranges are blocked).
- **Cluster and GitHub:** none.

## Mealie user setup

1. In Mealie, as an admin: **Admin → Users → Create user**. Name it "Munchlax" and put it in the same group and household as the family. Leave Administrator, and the manage, invite and organize permissions, off.
2. Log in as Munchlax: **Profile → API Tokens**, create a token.
3. Put it in `toolhive/servers/mealie-munchlax/secret.sops.yaml` as `MEALIE_API_KEY`.

Anything Munchlax creates shows Munchlax as the author in Mealie.

## Grocy user setup

1. In Grocy, as an admin: **Manage users → Add**. Name it "Munchlax". Under **Permissions**, turn on the stock permissions and leave user management, master data and settings off.
2. Log in as Munchlax: **user menu → Manage API keys → Add**.
3. Put it in `toolhive/servers/grocy-munchlax/secret.sops.yaml` as `GROCY_API_KEY`.

Stock changes Munchlax makes show the Munchlax user in Grocy's stock journal.

## Discord bot setup

Same steps as [Diglett](../diglett/README.md#discord-bot-setup), with a bot named "Munchlax" and its own channel. `app/secret.sops.yaml` needs:

- `DISCORD_BOT_TOKEN`: the bot token.
- `DISCORD_ALLOWED_USERS`: the Discord user IDs allowed to use it, comma-separated, for example `"111,222"`.
- `DISCORD_HOME_CHANNEL`: the home channel ID, for example `"1234567890"`.

If something fails, ask Munchlax for details to get the failed step and the exact error.

## Usage

- "what's for dinner this week?" / "plan dinners for next week using chicken and rice"
- "add the ingredients for lasagna to the shopping list"
- "save this recipe: <link>" / a photo of a recipe card or cookbook page
- a photo of a receipt or of what was bought: "add these to the pantry"
- "we made the tacos last night, 5 stars"
- "what's expiring in the next two weeks?" / "what's in the chest freezer?"
- "we used the last of the ground beef" / "move two packs of chicken from the chest freezer to the fridge"
- "what can I make for dinner with what we have?"
- Schedule it: "every Sunday at 4pm, suggest a dinner plan for the week and ask before adding it".
- Say `/new` to start a fresh conversation.
