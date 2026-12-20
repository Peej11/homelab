# Munchlax

PicoClaw agent for the household: recipes, meal plans and shopping lists in [Mealie](../../mealie), over Discord. It runs on the llmkube router and its own ToolHive `mealie-munchlax` MCP server ([timo-reymann/mealie-mcp-server](https://github.com/timo-reymann/mealie-mcp-server)). Its instructions are in `AGENT.md`, inside `app/cm.sops.yaml`.

## Permissions

- **Mealie:** a dedicated Mealie user, through the `mealie-munchlax` MCP server. Only Munchlax can reach that server, and only that server can reach Mealie besides the gateway. ToolHive exposes only the 30 tools in `toolhive/servers/mealie-munchlax/mcptoolconfig.yaml`:
  - read recipes, meal plans, shopping lists, foods, units, tags, categories and tools
  - create and change meal plans
  - add and update shopping list items, and add a recipe's ingredients to a list
  - create recipes, rate them, mark them as made

  It can't edit or delete existing recipes, delete anything else, or change categories, tags, foods or units.
- **Web:** SearXNG search, plus `web_fetch` to read recipe pages. Egress is HTTPS to the public internet only (private ranges are blocked).
- **Cluster and GitHub:** none.

## Mealie user setup

1. In Mealie, as an admin: **Admin → Users → Create user**. Name it "Munchlax" and put it in the same group and household as the family. Leave Administrator, and the manage, invite and organize permissions, off.
2. Log in as Munchlax: **Profile → API Tokens**, create a token.
3. Put it in `toolhive/servers/mealie-munchlax/secret.sops.yaml` as `MEALIE_API_KEY`.

Anything Munchlax creates shows Munchlax as the author in Mealie.

## Discord bot setup

Same steps as [Diglett](../diglett/README.md#discord-bot-setup), with a bot named "Munchlax" and its own channel. `app/secret.sops.yaml` needs:

- `DISCORD_TOKEN`: the bot token.
- `DISCORD_ALLOW_FROM`: the Discord user IDs allowed to use it, comma-separated, for example `"111,222"`. The init container renders them into `allow_from`.
- `DISCORD_REASONING_CHANNEL_ID` (optional): the ID of a private channel only you can see. Munchlax posts its reasoning there, keeping the family channel clean. The bot needs View Channel and Send Messages in it. Leave the key out to turn this off.

If something fails, reply "details" in the chat to get the failed step and the exact error.

## How config works

Same as Diglett. On every start, an init container renders `config.json` from the template and copies `AGENT.md` into the workspace. `__DISCORD_ALLOW_FROM__` is the placeholder.

## Usage

- "what's for dinner this week?" / "plan dinners for next week using chicken and rice"
- "add the ingredients for lasagna to the shopping list"
- "save this recipe: <link>"
- "we made the tacos last night, 5 stars"
- Schedule it: "every Sunday at 4pm, suggest a dinner plan for the week and ask before adding it".
