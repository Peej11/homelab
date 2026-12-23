#!/usr/bin/env bash
# Manually hand vision's RTX 3090 between the host (NVIDIA driver) and the gaming VM (vfio-pci).
#
#   scripts/gpu-mode.sh status   show driver binding, holders, labels and resources
#   scripts/gpu-mode.sh vm       host -> vfio-pci (run before `virtctl start gaming -n vms`)
#   scripts/gpu-mode.sh host     vfio-pci -> host (run after the VM has fully stopped)
#
# Rebooting vision always returns the GPU to the NVIDIA driver (vfio_pci is loaded without ids).
#
# The gpu-switcher controller does this automatically on VM start/stop. Pause it before switching by hand:
#   kubectl annotate node vision gpu.homelab/switcher=paused --overwrite
#   kubectl annotate node vision gpu.homelab/switcher-
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export TALOSCONFIG="${TALOSCONFIG:-$ROOT_DIR/talos/clusterconfig/talosconfig}"

NODE=vision
NODE_IP=10.211.50.16
GPU=0000:69:00.0
AUDIO=0000:69:00.1
IOMMU_GROUP=16
PERSISTENCED=ext-nvidia-persistenced
VM_NS=vms
VM_NAME=gaming
VFIO_RESOURCE=nvidia.com/GA102_GEFORCE_RTX_3090
HELPER_IMAGE=docker.io/library/alpine:3.23.3@sha256:25109184c71bdad752c8312a8623239686a9a2071e8825f20acb8f2198c3f659

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

node_exec() {
  local name="gpu-mode-$(date +%s)" phase="" manifest
  manifest=$(python3 -I - "$name" "$NODE" "$HELPER_IMAGE" "$1" <<'PY'
import json, sys
name, node, image, script = sys.argv[1:]
print(json.dumps({
    "apiVersion": "v1", "kind": "Pod",
    "metadata": {"name": name, "namespace": "kube-system", "labels": {"app.kubernetes.io/name": "gpu-mode"}},
    "spec": {
        "nodeName": node, "hostPID": True, "restartPolicy": "Never",
        "priorityClassName": "system-node-critical",
        "tolerations": [{"operator": "Exists"}],
        "containers": [{
            "name": "helper", "image": image, "command": ["/bin/sh", "-c", script],
            "securityContext": {"privileged": True},
            "resources": {"requests": {"cpu": "10m", "memory": "32Mi"}, "limits": {"memory": "32Mi"}},
        }],
    },
}))
PY
)
  kubectl apply -f - <<<"$manifest" >/dev/null
  for _ in $(seq 1 60); do
    phase=$(kubectl -n kube-system get pod "$name" -o jsonpath='{.status.phase}' 2>/dev/null || true)
    [[ "$phase" == Succeeded || "$phase" == Failed ]] && break
    sleep 2
  done
  kubectl -n kube-system logs "$name" 2>/dev/null || true
  kubectl -n kube-system delete pod "$name" --wait=false >/dev/null 2>&1 || true
  [[ "$phase" == Succeeded ]]
}

driver_of() {
  local link
  link=$(talosctl -n "$NODE_IP" ls -l "/sys/bus/pci/devices/$1" 2>/dev/null | awk '$NF ~ /drivers\// && $(NF-2) == "driver" {print $NF}')
  [[ -n "$link" ]] && basename "$link" || echo none
}

holders_script='found=0
for p in /proc/[0-9]*; do
  for f in "$p"/fd/*; do
    l=$(readlink "$f" 2>/dev/null) || continue
    case "$l" in /dev/nvidia*|/dev/dri/*)
      echo "  pid ${p#/proc/} ($(cat "$p"/comm 2>/dev/null)) holds $l"; found=1; break;;
    esac
  done
done
[ "$found" = 0 ] && echo "  no open /dev/nvidia* or /dev/dri/* handles"
[ "$found" = 0 ]'

gpu_allocatable() {
  kubectl get node "$NODE" -o json | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["status"]["allocatable"].get(sys.argv[1], "0"))' "$1"
}

vmi_exists() {
  local phase
  phase=$(kubectl -n "$VM_NS" get vmi "$VM_NAME" -o jsonpath='{.status.phase}' 2>/dev/null) || return 1
  [[ "$phase" != Succeeded && "$phase" != Failed ]]
}

wait_for() {
  local desc=$1 tries=$2; shift 2
  for i in $(seq 1 "$tries"); do
    "$@" && return 0
    printf '    waiting for %s (%d/%d)\n' "$desc" "$i" "$tries"
    sleep 10
  done
  return 1
}

no_device_plugin_pod() {
  [[ -z "$(kubectl -n gpu-operator get pods --field-selector spec.nodeName=$NODE -o json 2>/dev/null | jq -r '.items[] | select(.metadata.ownerReferences[]?.kind == "DaemonSet") | .metadata.name')" ]]
}

nvidia_gpu_gone() { [[ "$(gpu_allocatable nvidia.com/gpu)" == 0 ]]; }

vfio_resource_ready() { [[ "$(gpu_allocatable "$VFIO_RESOURCE")" == 1 ]]; }

gpu_pods() {
  kubectl get pods -A --field-selector "spec.nodeName=$NODE" -o json | python3 -I -c '
import json, sys
for p in json.load(sys.stdin)["items"]:
    if any("nvidia.com/gpu" in (c.get("resources", {}).get("limits") or {}) for c in p["spec"]["containers"]):
        print(p["metadata"]["namespace"], p["metadata"]["name"])'
}

cmd_status() {
  log "PCI drivers"
  echo "  $GPU   $(driver_of "$GPU")"
  echo "  $AUDIO   $(driver_of "$AUDIO")"
  log "/dev/vfio on $NODE"
  talosctl -n "$NODE_IP" ls /dev/vfio 2>/dev/null | awk 'NR>1 {print "  " $2}'
  log "Talos service $PERSISTENCED"
  talosctl -n "$NODE_IP" service "$PERSISTENCED" 2>/dev/null | awk '/^STATE|^HEALTH/ {print "  " $0}' || true
  log "Node label nvidia.com/gpu.deploy.operands: $(kubectl get node "$NODE" -o jsonpath='{.metadata.labels.nvidia\.com/gpu\.deploy\.operands}')"
  log "gpu-switcher annotation: $(kubectl get node "$NODE" -o jsonpath='{.metadata.annotations.gpu\.homelab/switcher}')"
  log "Allocatable nvidia.com/gpu=$(gpu_allocatable nvidia.com/gpu) $VFIO_RESOURCE=$(gpu_allocatable "$VFIO_RESOURCE")"
  log "GPU pods on $NODE"
  gpu_pods | sed 's/^/  /'
  log "Open GPU handles on $NODE"
  node_exec "$holders_script" || true
}

cmd_vm() {
  [[ "$(driver_of "$GPU")" == vfio-pci ]] && { log "GPU already bound to vfio-pci"; cmd_status; return; }

  log "1/7 Removing GPU Operator components from $NODE"
  kubectl label node "$NODE" nvidia.com/gpu.deploy.operands=false --overwrite >/dev/null
  wait_for "GPU Operator pods to leave $NODE" 18 no_device_plugin_pod || die "GPU Operator pods still on $NODE"

  log "2/7 Waiting for kubelet to drop nvidia.com/gpu (endpoint grace period is up to 5m)"
  wait_for "nvidia.com/gpu allocatable to reach 0" 36 nvidia_gpu_gone || die "nvidia.com/gpu still allocatable"

  log "3/7 Deleting GPU pods on $NODE (they will stay Pending until host mode)"
  while read -r ns name; do
    [[ -n "$name" ]] || continue
    echo "  $ns/$name"
    kubectl -n "$ns" delete pod "$name" --wait=true --timeout=180s >/dev/null
  done < <(gpu_pods)

  log "4/7 Stopping $PERSISTENCED"
  talosctl -n "$NODE_IP" service "$PERSISTENCED" stop
  wait_for "$PERSISTENCED to stop" 6 bash -c "! talosctl -n $NODE_IP service $PERSISTENCED 2>/dev/null | grep -qE '^STATE +Running'" \
    || die "$PERSISTENCED still running"

  log "5/7 Checking for open GPU handles"
  node_exec "$holders_script" || die "something still holds the GPU; not unbinding (run '$0 host' to restore)"

  log "6/7 Binding $GPU and $AUDIO to vfio-pci"
  node_exec "set -e
[ -d /sys/bus/pci/drivers/vfio-pci ] || { echo 'vfio-pci driver not loaded (Talos patch applied?)'; exit 1; }
for d in $GPU $AUDIO; do
  dev=/sys/bus/pci/devices/\$d
  echo vfio-pci > \$dev/driver_override
  if [ -e \$dev/driver ]; then echo \$d > \$dev/driver/unbind; fi
  echo \$d > /sys/bus/pci/drivers_probe
  echo \"  \$d -> \$(basename \$(readlink \$dev/driver))\"
done" || die "vfio-pci bind failed"
  talosctl -n "$NODE_IP" ls "/dev/vfio/$IOMMU_GROUP" >/dev/null 2>&1 || die "/dev/vfio/$IOMMU_GROUP did not appear"

  log "7/7 Restarting virt-handler on $NODE so KubeVirt discovers the device"
  kubectl -n kubevirt delete pod -l kubevirt.io=virt-handler --field-selector "spec.nodeName=$NODE" --wait=true >/dev/null
  wait_for "$VFIO_RESOURCE to be allocatable" 18 vfio_resource_ready || die "$VFIO_RESOURCE not advertised"

  log "GPU is in VM mode. Start the VM with: virtctl start $VM_NAME -n $VM_NS"
}

cmd_host() {
  vmi_exists && die "VMI $VM_NS/$VM_NAME still exists; stop it first: virtctl stop $VM_NAME -n $VM_NS"

  log "1/4 Returning $GPU and $AUDIO from vfio-pci to the host"
  node_exec "set -e
for d in $GPU $AUDIO; do
  dev=/sys/bus/pci/devices/\$d
  echo > \$dev/driver_override
  if [ -e \$dev/driver ] && [ \"\$(basename \$(readlink \$dev/driver))\" = vfio-pci ]; then echo \$d > \$dev/driver/unbind; fi
  echo \$d > /sys/bus/pci/drivers_probe
  if [ -e \$dev/driver ]; then echo \"  \$d -> \$(basename \$(readlink \$dev/driver))\"; else echo \"  \$d -> none\"; fi
done" || die "rebind failed; rebooting $NODE restores the NVIDIA driver"
  [[ "$(driver_of "$GPU")" == nvidia ]] || die "GPU not bound to nvidia; rebooting $NODE restores it"

  log "2/4 Starting $PERSISTENCED"
  talosctl -n "$NODE_IP" service "$PERSISTENCED" start || true

  log "3/4 Re-enabling GPU Operator components on $NODE"
  kubectl label node "$NODE" nvidia.com/gpu.deploy.operands- >/dev/null 2>&1 || true

  log "4/4 Waiting for nvidia.com/gpu to come back"
  wait_for "nvidia.com/gpu allocatable" 18 bash -c "[[ \$(kubectl get node $NODE -o jsonpath='{.status.allocatable.nvidia\.com/gpu}') -gt 0 ]]" \
    || die "nvidia.com/gpu not advertised; check the gpu-operator pods on $NODE"

  log "GPU is back on the host; Pending GPU pods will schedule on their own"
}

case "${1:-}" in
  status) cmd_status ;;
  vm) cmd_vm ;;
  host) cmd_host ;;
  *) echo "usage: $0 {status|vm|host}" >&2; exit 2 ;;
esac
