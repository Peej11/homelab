# Agents

Each agent gets its own subdirectory and its own namespace, `agent-<name>`. Agents are named after Pokémon.

| Agent | Framework | Purpose |
|---|---|---|
| [Diglett](./diglett) | PicoClaw | Cluster and GitHub troubleshooting over Discord |
| [Machop](./machop) | PicoClaw | Personal trainer: training phase, workout log and body goals |
| [Munchlax](./munchlax) | PicoClaw | Household meal planning, shopping lists and recipes in Mealie |
| [Squirtle](./squirtle) | Hermes Agent | General questions, web search and read-only GitHub over Discord |
| [Smeargle](./smeargle) | Hermes Agent | Reviews Renovate PRs and posts a verdict comment |

## Adding an agent

1. Create `agents/<name>/` following the layout of `diglett/`, and list it in `agents/kustomization.yaml`.
2. In the agent's own `app/netpol.yaml`, allow egress to everything it calls.
3. Allow the agent's namespace in the ingress policy of each of those services: the llmkube router in `llmkube/router/app/netpol.yaml`, SearXNG in `searxng/app/netpol.yaml`, and the MCP servers in `toolhive/operator/app/netpol.yaml`.
4. Give each agent only the MCP servers it needs. Shared read-only servers allow their clients in `allow-mcp-readonly-clients`. A server with write access gets its own instance and its own ingress policy, so no other agent can reach it (for example `github-smeargle`).
