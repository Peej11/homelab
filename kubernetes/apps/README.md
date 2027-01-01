# Applications

### [ADS-B Ultrafeeder](https://github.com/sdr-enthusiasts/docker-adsb-ultrafeeder)
An ADS-B data collector that bundles [readsb](https://github.com/wiedehopf/readsb), the [tar1090](https://github.com/wiedehopf/tar1090) map interface, [graphs1090](https://github.com/wiedehopf/graphs1090), and an MLAT client into a single container. It can pull aircraft data from an SDR or over the network, display it on a local map with tracks and heatmaps, and forward it to one or more aggregators. This install is map-only: it ingests the Beast stream from the receiver and renders the map, while the receiver keeps feeding the aggregators itself so MLAT stays on the hardware whose clock it depends on.

### [Agents](./agents)
AI agents, each in its own `agents/<name>` directory and `agent-<name>` namespace. They use the LLMKube router for inference and ToolHive MCP servers for tools.

- **[Diglett](https://github.com/NousResearch/hermes-agent)**: A troubleshooting agent, built on Nous Research's Hermes Agent. It has read-only access to the cluster and uses the `kube-ro`, `github-ro` and `prometheus` MCP servers. It can search the web through SearXNG and schedule recurring prompts with cron. Shell, browser, code execution and page fetching are disabled.
- **[Machop](https://github.com/sipeed/picoclaw)**: A personal trainer, built on PicoClaw. It keeps track of the current training phase, logs workouts and body readings reported in chat, and suggests when to push harder or ease off. It reads Apple Health workout history and weekly training volume from [Worn](https://github.com/Peej11/worn) through its own [worn-mcp](https://github.com/Peej11/worn-mcp) server, which holds a read-only Worn token. It can search the web through SearXNG and schedule check-ins with cron. It has no cluster or GitHub access.
- **[Munchlax](https://github.com/NousResearch/hermes-agent)**: A kitchen helper for the household, built on Nous Research's Hermes Agent. It finds recipes, plans meals, adds to shopping lists, and saves new recipes from links into [Mealie](https://github.com/mealie-recipes/mealie), and tracks pantry, fridge and freezer stock in [Grocy](https://github.com/grocy/grocy). It uses its own Mealie and Grocy MCP servers, each limited to an allowlist of tools and a dedicated user, so it can't edit or delete existing recipes or Grocy products. It searches the web through SearXNG and reads recipe pages through its own `fetch-munchlax` MCP server, [StacklokLabs/gofetch](https://github.com/StacklokLabs/gofetch), which fetches a page and returns it as markdown. It can schedule recurring prompts with cron. It has no cluster or GitHub access.
- **[Squirtle](https://github.com/NousResearch/hermes-agent)**: A general-purpose assistant, built on Nous Research's Hermes Agent. It answers everyday and technical questions, searches the web through SearXNG and reads GitHub through the shared read-only `github-ro` MCP server. It opens pull requests against this repo as the `peej-squirtle` GitHub App through its own `github-squirtle` MCP server, limited to creating branches, committing files and opening or editing PRs, so it can't merge, approve or push to `main`. It has no cluster access. Shell, browser, code execution and page fetching are disabled.
- **[Smeargle](https://github.com/NousResearch/hermes-agent)**: Reviews Renovate pull requests, built on Nous Research's Hermes Agent. It reads each PR's diff and release notes, checks whether breaking changes touch this repo, and posts a single verdict comment that it updates in place. It uses its own GitHub MCP server, limited to reading PRs and releases and writing comments, so it can't merge, approve or edit. It reads live cluster state through the shared read-only `kube-ro` MCP server when a verdict depends on what's running, and can search the web through SearXNG. It's an always-on agent on Discord with long-term memory, skills it writes itself and cron, and keeps its state in SQLite on an RBD volume. Shell, browser and code execution are disabled.

### [Alert Manager](https://github.com/prometheus/alertmanager)
The Alertmanager handles alerts sent by client applications such as the Prometheus server. It takes care of deduplicating, grouping, and routing them to the correct receiver integrations such as email, PagerDuty, OpsGenie, or many other mechanisms thanks to the webhook receiver. It also takes care of silencing and inhibition of alerts. Installed as part of kube-prometheus-stack.

### [App Template](https://github.com/bjw-s-labs/helm-charts/tree/main/charts/other/app-template)
A generic Helm chart for deploying single-workload applications that don't ship a chart of their own. The `OCIRepository` lives once in the `app-template` namespace and every `HelmRelease` in the cluster points at it with a `chartRef`, so the chart version is bumped in one place rather than per app.

### [Backblaze B2 Backup](https://github.com/rclone/rclone)
A set of `CronJob`s that push the SMB share PVCs to a Backblaze B2 bucket with rclone, one job per share. Data is encrypted client-side through an rclone `crypt` remote so B2 only ever holds ciphertext, an init container refuses to run if the source PVC looks empty, and each job reports success or failure to a webhook.

### [Cert-Manager](https://github.com/cert-manager/cert-manager)
Cert-manager is a X.509 certificate manager for Kubernetes. It adds multiple certificate and issuer resources to your cluster can help you automate obtaininig, renewing, and using your certificates.

### [Cloudflare DNS (External DNS)](https://github.com/kubernetes-sigs/external-dns)
ExternalDNS synchronizes exposed Kubernetes Services and Ingresses with DNS providers.

### [Cloudflare Tunnel](https://github.com/cloudflare/cloudflared)
A tunneling daemon that proxies traffic from the Cloudflare network to your origins. This daemon sits between Cloudflare network and your origin (e.g. a webserver). Cloudflare attracts client requests and sends them to you via this daemon, without requiring you to poke holes on your firewall --- your origin can remain as closed as possible. Extensive documentation can be found in the Cloudflare Tunnel section of the Cloudflare Docs.

### [Cilium](https://github.com/cilium/cilium)
Cilium is an open source, cloud native solution for providing, securing, and observing network connectivity between workloads, fueled by the revolutionary Kernel technology eBPF

### [CoreDNS](https://github.com/coredns/coredns)
CoreDNS is a fast and flexible DNS server. The key word here is flexible: with CoreDNS you are able to do what you want with your DNS data by utilizing plugins. If some functionality is not provided out of the box you can add it by writing a plugin. CoreDNS is a Cloud Native Computing Foundation graduated project.

### [CloudNative Postgres Operator](https://github.com/cloudnative-pg/cloudnative-pg)
CloudNativePG is a comprehensive open source platform designed to seamlessly manage PostgreSQL databases within Kubernetes environments, covering the entire operational lifecycle from initial deployment to ongoing maintenance. The main component is the CloudNativePG operator. Deploy a Postgres `Cluster` to [define your deployment](https://cloudnative-pg.io/documentation/1.25/cloudnative-pg.v1/#Cluster).
```
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: cluster-example
  namespace: default
spec:
  instances: 3
  storage:
    size: 1Gi
```

### [Containerized Data Importer](https://github.com/kubevirt/containerized-data-importer)
CDI is the KubeVirt companion operator for getting disk images into PersistentVolumeClaims. A `DataVolume` can import from an HTTP URL or registry, clone another PVC, or wait for an upload. Here it is used to receive the Windows installer ISO via `virtctl image-upload` through a port-forward to the upload proxy.

### [CSI Driver NFS](https://github.com/kubernetes-csi/csi-driver-nfs)
This driver allows Kubernetes to access NFS servers on both Linux and Windows nodes, plugin name: `nfs.csi.k8s.io`.

### [CSI Driver SMB](https://github.com/kubernetes-csi/csi-driver-smb)
This driver allows Kubernetes to access SMB servers on both Linux and Windows nodes, plugin name: `smb.csi.k8s.io`.

### [Descheduler](https://github.com/kubernetes-sigs/descheduler)
The descheduler can be used to rebalance clusters by evicting pods that can potentially be scheduled on better nodes. In its default configuration, it runs as a CronJob to periodically check and optimize pod placement based on configurable strategies.

### [Device Plugin](https://github.com/squat/generic-device-plugin)
The generic-device-plugin enables allocating generic Linux devices, such as serial devices, the FUSE device, or video cameras, to Kubernetes Pods. This allows devices that don't require special drivers to be advertised to the cluster and scheduled, enabling various use-cases.

### [Echo](https://github.com/mendhak/docker-http-https-echo)
A tiny HTTP server that echoes the request it received back as JSON. Deployed in the `default` namespace as a permanent test target for verifying Gateway routing, TLS termination, and NetworkPolicy behaviour without disturbing a real application.

### [Envoy Gateway](https://github.com/envoyproxy/gateway)
Envoy Gateway is an open source project for managing Envoy Proxy as a standalone or Kubernetes-based application gateway. Gateway API resources are used to dynamically provision and configure the managed Envoy Proxies.

### [Flux Extensions](https://github.com/fluxcd/flux2/)
- [Flux Operator](https://github.com/controlplaneio-fluxcd/flux-operator) - Flux itself is installed and upgraded by the Flux Operator rather than by `flux bootstrap`. The operator reconciles a `FluxInstance` resource that declares the distribution version and enabled components, which means controller upgrades happen through a commit like everything else.
- [Monitoring Alerts](https://fluxcd.io/flux/monitoring/alerts/) - This guide will help you setup alerts that use the notification controller. Many Flux `kind`s can be monitored and send alerts based on state changes or errors. Cross-namespace references are difficult (by design) so I've done a single secret in `flux-system` as well as the provider which references it. The alert can point to objects in other namespaces so this removes the need for replicating resources across namespaces.
- [Webhook Receivers](https://fluxcd.io/flux/guides/webhook-receivers/) - With cert-manager installed and the ability to create certificates for custom domains, we can turn Flux into a push-based pipeline that will trigger a sync any time there's a commit.

### [Gatus](https://github.com/TwiN/gatus)
Gatus is a developer-oriented health dashboard that gives you the ability to monitor your services using HTTP, ICMP, TCP, and even DNS queries as well as evaluate the result of said queries by using a list of conditions on values like the status code, the response time, the certificate expiration, the body and many others. The icing on top is that each of these health checks can be paired with alerting via Slack, Teams, PagerDuty, Discord, Twilio and many more.

### [Gatus Sidecar](https://github.com/home-operations/gatus-sidecar)
A powerful Kubernetes sidecar that automatically generates Gatus monitoring configuration from Kubernetes resources including Ingress, Gateway API HTTPRoute, and Service resources. Routes are opted out with a `gatus.home-operations.com/enabled: "false"` annotation, so new applications appear on the status page as soon as their `HTTPRoute` is created with no config change of their own.

### [Glance](https://github.com/glanceapp/glance)
A lightweight, highly customizable dashboard that displays your feeds in a beautiful, streamlined interface.

### [Grafana](https://github.com/grafana/grafana)
Grafana lets you query, visualize, alert on, and explore your metrics, logs, and traces wherever they're stored. This install is a part of the [kube-prometheus-stack](https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack) which is helpful for monitoring a K8S cluster. It comes with many helpful default dashboards. The default credentials for this install is `admin`/`prom-operator`.

### [GPU Operator](https://github.com/NVIDIA/gpu-operator)
The NVIDIA GPU Operator manages the software components needed to run GPU workloads on Kubernetes. Here the driver comes from the Talos `nvidia-open-gpu-kernel-modules` and `nvidia-container-toolkit` extensions, and the operator installs the NVIDIA Container Toolkit, the device plugin (time-sliced into 8 shares of the RTX 3090), GPU feature discovery and the DCGM exporter for Prometheus. Pods get the GPU through CDI by requesting `nvidia.com/gpu`, with no RuntimeClass needed.

### [GPU Switcher](./gpu-switcher)
A small controller that hands a GPU between the host and VM. While the VM's instance is active it labels vision `nvidia.com/gpu.deploy.operands=false` so the GPU Operator removes its components, evicts the GPU workloads (Plex, Handbrake, LLMKube models) so they wait as Pending, stops `nvidia-persistenced` through the Talos API, binds the card to `vfio-pci`, and restarts `virt-handler` so KubeVirt advertises it. When the VM stops it reverses every step. It's a stdlib Python loop in the official Python image with `talosctl` mounted as an image volume, scoped RBAC, and a Talos `os:operator` service account. Annotate vision with `gpu.homelab/switcher=paused` to switch by hand with `scripts/gpu-mode.sh`.

GPU workloads are found dynamically, but new ones have to follow these rules:
- **Request the GPU as a resource.** Any pod on vision with an `nvidia.com/gpu` limit is evicted, in any namespace. A pod that uses the GPU without requesting the resource isn't evicted, so the switcher refuses to unbind and the VM stays Pending (the logs name the process holding the GPU).
- **Namespaces need a RoleBinding.** The switcher can only delete pods in `media`, `llmkube` and `kubevirt`. A GPU workload in any other namespace makes the switcher log a 403 and retry while the VM stays Pending. Add a `gpu-switcher-delete-pods` RoleBinding for the namespace in `gpu-switcher/app/rbac.yaml`.
- **Eviction is a plain pod delete.** Jobs in progress (for example a Handbrake encode) are killed, and bare pods without a controller aren't recreated.

### [Grocy](https://github.com/grocy/grocy)
Grocy is a web-based self-hosted groceries & household management solution for your home. Uses the LinuxServer [Docker image](https://hub.docker.com/r/linuxserver/grocy).

### [HandBrake](https://github.com/HandBrake/HandBrake)
HandBrake is an open-source video transcoder for converting media into widely supported formats. Runs the [jlesage/handbrake](https://hub.docker.com/r/jlesage/handbrake) web-GUI image with NVENC encoding to convert files from the rips PVC into the processed library; the web UI is protected by an Envoy Gateway `SecurityPolicy` with basic auth.

### [Hangar](https://github.com/hangar-hub/hangar)
Hangar is a self-hosted model and dataset hub, compatible with the Hugging Face Hub API, git, Ollama and LM Studio. Use it as a private Hugging Face Hub alternative, a model registry for your own models, or a Hugging Face mirror that also works on an air-gapped network. Here it runs as a pull-through cache for LLMKube, with files stored in the Ceph object store. A weekly `hangar-report` CronJob posts mirrored models that no LLMKube `Model` references to Discord.

### [Home Assistant](https://github.com/home-assistant/core)
Home Assistant is a home automation toolkit that lets you automate and control your home. Changes to `configuration.yaml` are required if you want to place Home Assistant behind a proxy. When doing the first-time install, disable the mount that maps the configmap to the pod. Let the deployment create the directory and necessary files first, then reconfigure the deployment to use your configmap which can be updated as needed. Reloader will take care of restarting it if you do any further configuration changes. Use `ws://localhost:3000` for the web-socket address in the z-wave integration instead of the detected IP address since the pod IP can change with restarts.

### [Homepage](https://github.com/gethomepage/homepage)
A modern, fully static, fast, secure fully proxied, highly customizable application dashboard with integrations for over 100 services and translations into multiple languages. Easily configured via YAML files or through docker label discovery.

### [Hypnos (TrueNAS Backup)](https://github.com/Peej11/hypnos)
A monthly `CronJob` that backs up the SMB shares to a TrueNAS box that stays powered off the rest of the time. The job powers the machine on over IPMI, unlocks the encrypted ZFS dataset, refuses to continue unless a marker file proves the dataset actually mounted, takes a pre-backup snapshot as a rollback point, then syncs and verifies each share with rclone before shutting the machine back down. Progress and failures are reported to a webhook.

### [K8S Gateway](https://codeberg.org/k8s-gateway/k8s_gateway)
A CoreDNS plugin that is very similar to k8s_external but supporting all types of Kubernetes external resources - Ingress, Service of type LoadBalancer, HTTPRoutes, TLSRoutes, GRPCRoutes from the Gateway API project.

### [KubeVirt](https://github.com/kubevirt/kubevirt)
KubeVirt runs virtual machines as Kubernetes workloads: each `VirtualMachine` becomes a `virt-launcher` pod running QEMU/KVM, scheduled, networked, and given storage like any other pod. The operator and its component NetworkPolicies come straight from the upstream release assets; VM workloads (and so `virt-handler`) are pinned to vision, where the RTX 3090 lives.

### [Kometa](https://github.com/Kometa-Team/Kometa)
Kometa (formerly Plex Meta Manager) manages Plex collections, overlays and metadata from YAML definitions, pulling lists and artwork from TMDb, IMDb and other sources.

### [KRR](https://github.com/robusta-dev/krr)
Kubernetes Resource Recommender queries Prometheus usage history and suggests CPU and memory requests for every container in the cluster. Runs as a weekly `CronJob`: krr writes a JSON report, then a small Python script in the same container picks the 10 largest CPU and memory gaps between current requests and recommendations and posts them to a dedicated Discord channel.

### [Linkding](https://github.com/sissbruecker/linkding)
Linkding is a bookmark manager that you can host yourself. It's designed be to be minimal, fast, and easy to set up using Docker. Backed by a CloudNativePG cluster rather than the bundled SQLite database.

### [LLMKube](https://github.com/defilantech/LLMKube)
LLMKube is a Kubernetes operator that turns LLM deployment into a two-line YAML problem. Define a Model and an InferenceService, and the operator handles downloading, caching, GPU scheduling, health checks, scaling, and exposing an OpenAI-compatible API. A `ModelPool` and `ModelRouter` sit in front of the services and present one OpenAI-compatible endpoint: requests naming a model that isn't resident trigger a swap, with a sticky policy and a swap budget so a busy model isn't evicted out from under an active conversation.

### [Mealie](https://github.com/mealie-recipes/mealie/)
Mealie is a self-hosted recipe manager, meal planner, and shopping list application. Backed by its own CloudNativePG cluster.

### [Metrics Server](https://github.com/kubernetes-sigs/metrics-server)
Metrics Server is a scalable, efficient source of container resource metrics for Kubernetes built-in autoscaling pipelines. Publishes resource usage to enable `HorizontalPodAutoscaler` and `VerticalPodAutoscaler`.

### [MySpeed](https://github.com/gnmyt/myspeed/)
Test analysis software that records your internet speed for up to 30 days.

### [Node Feature Discovery](https://github.com/kubernetes-sigs/node-feature-discovery)
Node Feature Discovery is an addon to detect node capabilities for Kubernetes. It detects hardware features available on each node in a Kubernetes cluster, and advertises those features using node labels and optionally node extended resources, annotations and node taints. Node Feature Discovery is compatible with any recent version of Kubernetes (v1.24+).

### [Open WebUI](https://github.com/open-webui/open-webui)
Open WebUI is an extensible, feature-rich, and user-friendly self-hosted AI platform designed to operate entirely offline. It supports various LLM runners like Ollama and OpenAI-compatible APIs, with built-in inference engine for RAG, making it a powerful AI deployment solution.

### [Plex](https://github.com/plexinc/pms-docker)
Plex Media Server organizes your video, music, and photo collections and streams them to your devices. Uses the mirrored [home-operations/plex](https://github.com/home-operations/containers/pkgs/container/plex) image.

### [Prometheus](https://github.com/prometheus/prometheus)
Prometheus is a great systems monitoring and alerting toolkit. It's the datasource that is used by Grafana to display your cluster statistics and information. This install is a part of the [kube-prometheus-stack](https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack) which is helpful for monitoring a K8S cluster.

### [Quantum Org Server](https://github.com/ghostncoffee/quantum-ledger)
Quantum Org Server is the self-hosted org sync server for Quantum Ledger, a Star Citizen economy tracker. Members' desktop apps sync mining runs, hauling contracts, trades, blueprints and hangars to it, and officers manage the org from its web dashboard. It also runs the built-in Discord bot for org stats, leaderboards and operations planning.

### [Reflector](https://github.com/emberstack/kubernetes-reflector)
Reflector is a Kubernetes addon designed to monitor changes to resources (`secret` and `configmap`) and reflect changes to mirror resources in the same or other namespaces.

### [Reloader](https://github.com/stakater/reloader)
Reloader will watch many resources for `ConfigMap` or `Secret` changes and automatically rollout an update for those changes. Simply add the annotation `reloader.stakater.com/auto: "true"` to your Deployment `.metadata`. See the [documentation](https://github.com/stakater/reloader#how-to-use-reloader) for more examples.

### [Renovate Operator](https://github.com/mogenius/renovate-operator)
[Renovate](https://github.com/renovatebot/renovate) is an automated dependency update tool. It helps to update dependencies in your code without needing to do it manually. When Renovate runs on your repo, it looks for references to dependencies (both public and private) and, if there are newer versions available, Renovate can create pull requests to update your versions automatically.

### [Rook/Ceph](https://github.com/rook/rook)
Rook is an open source cloud-native storage orchestrator for Kubernetes, providing the platform, framework, and support for Ceph storage to natively integrate with Kubernetes.

### [Samba](https://github.com/crazy-max/docker-samba)
An SMB file server that exports PVCs to the LAN, so the cluster's storage is reachable from desktops without any Kubernetes knowledge. These are the same volumes the Backblaze and TrueNAS backup jobs mount, which is how workstation files end up covered by cluster backups.

### [SearXNG](https://github.com/searxng/searxng)
A privacy-respecting metasearch engine that queries many search engines and combines the results without tracking. It runs internal-only, with no HTTPRoute, and exists as Diglett's web search backend through its JSON API. Only Diglett's pod can reach it, and the limiter is off because nothing public talks to it.

### [Snapshot Controller](https://github.com/kubernetes-csi/external-snapshotter)
The CSI snapshotter is part of Kubernetes implementation of Container Storage Interface (CSI) and implements both the volume snapshot and the volume group snapshot feature.

### [Spegel](https://github.com/spegel-org/spegel)
Spegel enables each node in a Kubernetes cluster to act as a local registry mirror, allowing nodes to share images between themselves. Any image already pulled by a node will be available for any other node in the cluster to pull. This has the benefit of reducing workload startup times and egress traffic as images will be stored locally within the cluster. On top of that it allows the scheduling of new workloads even when external registries are down.

### [Tailscale](https://github.com/tailscale/tailscale)
Tailscale is a mesh VPN built on WireGuard that connects devices across networks without opening firewall ports. The [Kubernetes operator](https://tailscale.com/kb/1236/kubernetes-operator) watches for annotated Services and Ingresses and provisions tailscaled proxy pods for them, putting individual cluster workloads on the tailnet without exposing them publicly. Proxies run as StatefulSets so each keeps a stable tailnet device identity across restarts, with a `ProxyGroup` providing redundant replicas and a `ProxyClass` customizing how those pods are scheduled and resourced.

### [Tautulli](https://github.com/Tautulli/Tautulli)
Tautulli is a monitoring and tracking tool for Plex, providing stats on watch history, streams, and library activity. Uses the mirrored [home-operations/tautulli](https://github.com/home-operations/containers/pkgs/container/tautulli) image.

### [Tika](https://github.com/apache/tika)
Apache Tika is a content analysis toolkit that detects and extracts text and metadata from over a thousand file types, including PDF, Office (xlsx, docx, pptx) and OpenDocument formats. Runs as a server alongside Open WebUI to extract document content for RAG, since the slim Open WebUI image ships without local extractors.

### [ToolHive](https://github.com/stacklok/toolhive)
A Kubernetes operator for running MCP servers as first-class, declarative resources instead of processes on a laptop. An `MCPServer` names a container image and a transport, and the operator brings up a `thv-proxyrunner` pod that creates the server's own workload and fronts it with a Service, so a tool is added to the cluster by committing a manifest. Egress is constrained per server through a `permissionProfile` rather than by trusting the server's own code. Installed as two charts, `toolhive-operator-crds` for the CRDs and `toolhive-operator` for the controller, with RBAC scoped to the `toolhive-system` and `toolhive` namespaces rather than the chart's default of cluster-wide. The proxy performs no authentication of its own — anything able to reach it is served — so MCP servers stay on the internal gateway and are reached only from workloads explicitly allowed by NetworkPolicy. A small `mcp-healer` CronJob works around [toolhive#6974](https://github.com/stacklok/toolhive/issues/6974): every 5 minutes it runs a real MCP handshake against each stdio server and, if it fails, restarts the backend and then the proxy together, because restarting either one alone breaks the session.

### [Tuppr](https://github.com/home-operations/tuppr)
A controller for managing automated upgrades of Talos Linux and Kubernetes. Target versions live in `TalosUpgrade` and `KubernetesUpgrade` resources that Renovate bumps by pull request, so an upgrade is just a merge. Both are gated on health checks that hold the rollout unless every node is `Ready`, Ceph reports `HEALTH_OK`, and each CloudNativePG cluster is healthy, and nodes are drained one at a time waiting for volume detach.

### [Valheim Game Server](https://github.com/community-valheim-tools/valheim-server-docker)
A Docker Container (with BepInEx and ValheimPlus support). Runs the community-maintained fork of the original `lloesche` image, which is no longer updated. The game ports are UDP, so the server sits outside the Gateway API path that every HTTP application uses.

### [Virtual Machines](https://kubevirt.io/user-guide/)
The `vms` namespace holds KubeVirt VMs and doubles as a sandbox for untrusted workloads. Every VM gets internet-only egress (all private, CGNAT, link-local, and multicast ranges blocked), public DNS instead of cluster DNS, and no service-account token. Inbound LAN access is opt-in per protocol through template labels (`vms.homelab/rdp`, `vnc`, `ssh`, `sunshine`). VMs can't reach each other, the cluster, or the LAN. The `gaming` VM is Windows 11 with Secure Boot, a persistent TPM, and a raw Ceph RBD system disk, streamed to Moonlight clients via Sunshine. Installer ISOs are uploaded into temporary CDI DataVolumes when needed and removed once the OS is installed.

### [VolSync](https://github.com/backube/volsync)
VolSync asynchronously replicates Kubernetes persistent volumes between clusters using either rsync or rclone. It also supports creating backups of persistent volumes via restic.

This install backs up app data PVCs nightly to Backblaze B2 with restic. Restic encrypts everything client-side, so B2 only ever holds ciphertext. Each PVC gets a `<pvc>-volsync` Flux Kustomization next to its app, which renders the shared template in [`kubernetes/templates/volsync`](../templates/volsync) into a ReplicationSource, a repository Secret and a NetworkPolicy that lets the mover reach B2. Each PVC has its own restic repository under `<namespace>/<pvc>` in the bucket. Credentials come from `volsync-secrets`, which Reflector copies into each namespace that has backups. The mover runs as the UID that owns the data.

CloudNativePG databases are backed up separately, because a copy of a running database's files isn't consistent. Each cluster gets a `<cluster>-pgdump` Flux Kustomization that renders [`kubernetes/templates/pgdump`](../templates/pgdump) into a nightly CronJob. It runs `pg_dump` against the cluster's read-only service and backs the dump up with restic to the same bucket, under `<namespace>/<cluster>-pg`.

### [Wiki.js](https://github.com/Requarks/wiki)
A modern, lightweight, and powerful wiki app built on NodeJS. This install is the D&D campaign wiki, backed by its own CloudNativePG cluster.

### [Worn](https://github.com/Peej11/worn)
Vibe coded app to link gear to Apple Fitness workouts and alert on user-defined intervals for maintenance or replacement. It also serves a read-only training API, used by Machop through [worn-mcp](https://github.com/Peej11/worn-mcp).

### [Z-Wave JS UI](https://github.com/zwave-js/zwave-js-ui)
Z-Wave control panel and MQTT gateway. Either can be enabled separately or both together. I've paired this with Home Assistant so I can control z-wave switches and outlets around the home via [this dongle](https://a.co/d/9HZfxjH). By running this in the same pod as Home Assistant, it's still accessible from HA via localhost and keeps the services and ingresses simple.
