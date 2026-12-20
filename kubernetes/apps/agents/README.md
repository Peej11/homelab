# Agents

Each agent gets its own subdirectory and its own namespace, `agent-<name>`. Agents are named after Pokémon.

| Agent | Framework | Purpose |
|---|---|---|
| [Diglett](./diglett) | PicoClaw | Cluster and GitHub troubleshooting over Discord |

## Adding an agent

1. Create `agents/<name>/` following the layout of `diglett/`, and list it in `agents/kustomization.yaml`.
2. In the agent's own `app/netpol.yaml`, allow egress to everything it calls.
3. Allow the agent's namespace in the ingress policy of each of those services: the llmkube router in `llmkube/router/app/netpol.yaml` and the MCP servers in `toolhive/operator/app/netpol.yaml`.
