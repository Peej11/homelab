#!/usr/bin/env python3
"""Hand vision's GPU between the host (NVIDIA driver) and a KubeVirt VM (vfio-pci).

Level-triggered loop: the GPU belongs to the VM while its VMI is active, and to the
host otherwise. Every step is idempotent and re-checked on each pass, so a crash or
restart mid-switch resumes where it left off. Annotate the node with
gpu.homelab/switcher=paused to stop the loop from acting (e.g. while using
scripts/gpu-mode.sh by hand).
"""
import json
import os
import ssl
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

NODE = os.environ["NODE_NAME"]
NODE_IP = os.environ["NODE_IP"]
GPU = os.environ["GPU_ADDR"]
AUDIO = os.environ["AUDIO_ADDR"]
VM_NS = os.environ["VM_NAMESPACE"]
VM_NAME = os.environ["VM_NAME"]
VFIO_RESOURCE = os.environ["VFIO_RESOURCE"]
PERSISTENCED = os.environ["PERSISTENCED_SERVICE"]
TALOSCTL = os.environ.get("TALOSCTL", "/opt/talosctl/talosctl")
INTERVAL = int(os.environ.get("INTERVAL", "10"))
FULL_CHECK_EVERY = int(os.environ.get("FULL_CHECK_EVERY", "300"))
HANDLER_RESTART_AFTER = int(os.environ.get("HANDLER_RESTART_AFTER", "180"))
HEARTBEAT = os.environ.get("HEARTBEAT_FILE", "/tmp/heartbeat")

LABEL = "nvidia.com/gpu.deploy.operands"
OPERATOR_NS = "gpu-operator"
PAUSE_ANNOTATION = "gpu.homelab/switcher"
GPU_RESOURCE = "nvidia.com/gpu"
DONE = None

SA = "/var/run/secrets/kubernetes.io/serviceaccount"
API = f"https://{os.environ['KUBERNETES_SERVICE_HOST']}:{os.environ['KUBERNETES_SERVICE_PORT']}"
TLS = ssl.create_default_context(cafile=f"{SA}/ca.crt")


def log(msg):
    print(f"{time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())} {msg}", flush=True)


def kube(method, path, body=None, query=None, content_type="application/json"):
    url = API + path + ("?" + urllib.parse.urlencode(query) if query else "")
    with open(f"{SA}/token") as f:
        token = f.read().strip()
    req = urllib.request.Request(
        url,
        data=json.dumps(body).encode() if body is not None else None,
        method=method,
        headers={"Authorization": f"Bearer {token}", "Content-Type": content_type, "Accept": "application/json"},
    )
    try:
        with urllib.request.urlopen(req, context=TLS, timeout=15) as resp:
            return json.load(resp)
    except urllib.error.HTTPError as err:
        if err.code == 404:
            return None
        raise RuntimeError(f"{method} {path}: HTTP {err.code}: {err.read()[:300].decode(errors='replace')}")


def get_node():
    return kube("GET", f"/api/v1/nodes/{NODE}")


def set_label(value):
    kube("PATCH", f"/api/v1/nodes/{NODE}", {"metadata": {"labels": {LABEL: value}}},
         content_type="application/merge-patch+json")


def allocatable(node, resource):
    return int(node["status"].get("allocatable", {}).get(resource, "0"))


def pods_on_node():
    return kube("GET", "/api/v1/pods", query={"fieldSelector": f"spec.nodeName={NODE}"})["items"]


def active(pod):
    return pod["status"].get("phase") not in ("Succeeded", "Failed")


def ref(pod):
    return f"{pod['metadata']['namespace']}/{pod['metadata']['name']}"


def uses_gpu(pod):
    containers = pod["spec"].get("containers", []) + pod["spec"].get("initContainers", [])
    return any(GPU_RESOURCE in ((c.get("resources") or {}).get("limits") or {}) for c in containers)


def is_launcher(pod):
    labels = pod["metadata"].get("labels", {})
    return (pod["metadata"]["namespace"] == VM_NS and labels.get("kubevirt.io") == "virt-launcher"
            and VM_NAME in (labels.get("kubevirt.io/domain"), labels.get("vm.kubevirt.io/name")))


def in_namespace_with_label(pod, namespace, key, value):
    return pod["metadata"]["namespace"] == namespace and pod["metadata"].get("labels", {}).get(key) == value


def is_operand(pod):
    owners = pod["metadata"].get("ownerReferences", [])
    return pod["metadata"]["namespace"] == OPERATOR_NS and any(o.get("kind") == "DaemonSet" for o in owners)


def delete_pod(pod):
    kube("DELETE", f"/api/v1/namespaces/{pod['metadata']['namespace']}/pods/{pod['metadata']['name']}")


def vm_wanted():
    vmi = kube("GET", f"/apis/kubevirt.io/v1/namespaces/{VM_NS}/virtualmachineinstances/{VM_NAME}")
    if vmi is None or vmi["metadata"].get("deletionTimestamp"):
        return False
    return vmi.get("status", {}).get("phase") not in ("Succeeded", "Failed")


def talos(*args):
    res = subprocess.run([TALOSCTL, "-n", NODE_IP, *args], capture_output=True, text=True, timeout=60)
    if res.returncode != 0:
        raise RuntimeError(f"talosctl {' '.join(args)}: {res.stderr.strip() or res.stdout.strip()}")
    return res.stdout


def persistenced_running():
    for line in talos("service", PERSISTENCED).splitlines():
        if line.startswith("STATE"):
            return line.split()[1] == "Running"
    raise RuntimeError(f"could not read state of {PERSISTENCED}")


def pci(addr, leaf=""):
    return f"/sys/bus/pci/devices/{addr}{'/' + leaf if leaf else ''}"


def driver(addr):
    link = pci(addr, "driver")
    return os.path.basename(os.readlink(link)) if os.path.exists(link) else None


def override(addr):
    with open(pci(addr, "driver_override")) as f:
        value = f.read().strip()
    return None if value in ("", "(null)") else value


def sysfs_write(path, value):
    with open(path, "w") as f:
        f.write(value)


def bind_vfio(addr):
    if driver(addr) == "vfio-pci":
        return
    sysfs_write(pci(addr, "driver_override"), "vfio-pci")
    if driver(addr):
        sysfs_write(pci(addr, "driver/unbind"), addr)
    sysfs_write("/sys/bus/pci/drivers_probe", addr)


def release_vfio(addr):
    sysfs_write(pci(addr, "driver_override"), "\n")
    if driver(addr) == "vfio-pci":
        sysfs_write(pci(addr, "driver/unbind"), addr)
    if driver(addr) is None:
        sysfs_write("/sys/bus/pci/drivers_probe", addr)


def gpu_device_nodes():
    drm = pci(GPU, "drm")
    nodes = tuple(f"/dev/dri/{n}" for n in os.listdir(drm)) if os.path.isdir(drm) else ()
    return ("/dev/nvidia",) + nodes


def holders(prefixes):
    found = []
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            fds = os.listdir(f"/proc/{pid}/fd")
        except OSError:
            continue
        for fd in fds:
            try:
                target = os.readlink(f"/proc/{pid}/fd/{fd}")
            except OSError:
                continue
            if target.startswith(prefixes):
                try:
                    with open(f"/proc/{pid}/comm") as f:
                        comm = f.read().strip()
                except OSError:
                    comm = "?"
                found.append(f"{comm}[{pid}] {target}")
                break
    return found


class Switcher:
    def __init__(self):
        self.handler_restarted_at = None
        self.last_full_check = 0.0
        self.last_message = None

    def settled(self, desired, node):
        labelled = node["metadata"].get("labels", {}).get(LABEL) == "false"
        if desired == "vm":
            return labelled and driver(GPU) == "vfio-pci" and allocatable(node, VFIO_RESOURCE) >= 1
        return (not labelled and driver(GPU) == "nvidia" and override(GPU) is None
                and allocatable(node, GPU_RESOURCE) > 0)

    def to_vm(self):
        node = get_node()
        if node["metadata"].get("labels", {}).get(LABEL) != "false":
            set_label("false")
            return f"labelled {NODE} {LABEL}=false to remove GPU Operator components"
        pods = [p for p in pods_on_node() if active(p)]
        plugin = [ref(p) for p in pods if is_operand(p)]
        if plugin:
            return f"waiting for {', '.join(plugin)} to leave {NODE}"
        if allocatable(node, GPU_RESOURCE) > 0:
            return f"waiting for kubelet to drop {GPU_RESOURCE} (up to 5m)"
        gpu_pods = [p for p in pods if uses_gpu(p)]
        if gpu_pods:
            for p in gpu_pods:
                if not p["metadata"].get("deletionTimestamp"):
                    delete_pod(p)
            return f"waiting for GPU pods to terminate: {', '.join(ref(p) for p in gpu_pods)}"
        if driver(GPU) != "vfio-pci" or driver(AUDIO) != "vfio-pci":
            if persistenced_running():
                talos("service", PERSISTENCED, "stop")
                return f"stopped {PERSISTENCED}"
            held = holders(gpu_device_nodes())
            if held:
                return f"GPU still held, not unbinding: {'; '.join(held)}"
            if not os.path.isdir("/sys/bus/pci/drivers/vfio-pci"):
                raise RuntimeError("vfio-pci driver is not loaded on the node")
            for addr in (GPU, AUDIO):
                bind_vfio(addr)
            if driver(GPU) != "vfio-pci":
                raise RuntimeError(f"{GPU} did not bind to vfio-pci (driver={driver(GPU)})")
            self.handler_restarted_at = None
            return f"bound {GPU} and {AUDIO} to vfio-pci"
        if allocatable(node, VFIO_RESOURCE) < 1:
            if self.handler_restarted_at is None or time.time() - self.handler_restarted_at > HANDLER_RESTART_AFTER:
                for p in pods:
                    if in_namespace_with_label(p, "kubevirt", "kubevirt.io", "virt-handler"):
                        delete_pod(p)
                self.handler_restarted_at = time.time()
                return f"restarted virt-handler on {NODE} so KubeVirt discovers {VFIO_RESOURCE}"
            return f"waiting for {VFIO_RESOURCE} to become allocatable"
        return DONE

    def to_host(self):
        pods = [p for p in pods_on_node() if active(p)]
        launchers = [ref(p) for p in pods if is_launcher(p)]
        if launchers:
            return f"waiting for {', '.join(launchers)} to exit"
        if driver(GPU) == "vfio-pci" or driver(AUDIO) == "vfio-pci" or override(GPU) or override(AUDIO):
            held = holders(("/dev/vfio/", "/dev/iommu"))
            if held:
                return f"vfio still held, not releasing: {'; '.join(held)}"
            for addr in (GPU, AUDIO):
                release_vfio(addr)
            if driver(GPU) != "nvidia":
                raise RuntimeError(f"{GPU} did not rebind to nvidia (driver={driver(GPU)}); rebooting {NODE} restores it")
            return f"returned {GPU} to the nvidia driver"
        if not persistenced_running():
            talos("service", PERSISTENCED, "start")
            return f"started {PERSISTENCED}"
        node = get_node()
        if LABEL in node["metadata"].get("labels", {}):
            set_label(None)
            return f"removed {LABEL} from {NODE} to bring back GPU Operator components"
        if allocatable(node, GPU_RESOURCE) == 0:
            return f"waiting for {GPU_RESOURCE} to come back"
        return DONE

    def say(self, message):
        if message != self.last_message:
            log(message)
            self.last_message = message

    def tick(self):
        node = get_node()
        if node["metadata"].get("annotations", {}).get(PAUSE_ANNOTATION) == "paused":
            self.say(f"paused by annotation {PAUSE_ANNOTATION}=paused on {NODE}")
            return
        desired = "vm" if vm_wanted() else "host"
        now = time.time()
        if self.settled(desired, node) and now - self.last_full_check < FULL_CHECK_EVERY:
            return
        message = self.to_vm() if desired == "vm" else self.to_host()
        if message is DONE:
            self.last_full_check = now
            self.say(f"GPU is in {desired} mode")
        else:
            self.last_full_check = 0.0
            self.say(f"[{desired}] {message}")

    def run(self):
        log(f"gpu-switcher started: node={NODE} gpu={GPU} audio={AUDIO} vm={VM_NS}/{VM_NAME}")
        while True:
            try:
                self.tick()
                delay = INTERVAL
            except Exception as err:
                self.say(f"error: {err}")
                delay = max(INTERVAL, 60)
            with open(HEARTBEAT, "w") as f:
                f.write(str(time.time()))
            time.sleep(delay)


if __name__ == "__main__":
    try:
        Switcher().run()
    except KeyboardInterrupt:
        sys.exit(0)
