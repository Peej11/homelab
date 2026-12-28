<div align="center">

### <img src="./res/k8s-logo.png" align="center" width="30px" height="30px"/> Homelab <img src="./res/talos-logo.png" align="center" width="28px" height="28px"/>

_... managed with Flux, Renovate, and Github Actions_ 🤖

![Dynamic Regex Badge](https://img.shields.io/badge/dynamic/regex?url=https%3A%2F%2Fraw.githubusercontent.com%2FPeej11%2Fhomelab%2Frefs%2Fheads%2Fmain%2Fkubernetes%2Fapps%2Ftuppr%2Fconfig%2Ftalosupgrade.yaml&search=(%5Cd%2B%5C.%5Cd%2B%5C.%5Cd%2B)&style=for-the-badge&logo=talos&logoColor=white&label=Talos) ![Dynamic Regex Badge](https://img.shields.io/badge/dynamic/regex?url=https%3A%2F%2Fraw.githubusercontent.com%2FPeej11%2Fhomelab%2Frefs%2Fheads%2Fmain%2Fkubernetes%2Fapps%2Ftuppr%2Fconfig%2Fkubernetesupgrade.yaml&search=(%5Cd%2B%5C.%5Cd%2B%5C.%5Cd%2B)&style=for-the-badge&logo=kubernetes&logoColor=white&label=Kubernetes)  
![Dynamic YAML Badge](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fraw.githubusercontent.com%2FPeej11%2Fhomelab%2Frefs%2Fheads%2Fmain%2Fkubernetes%2Fapps%2Frenovate-operator%2Fapp%2Focirepo.yaml&query=spec.ref.tag&style=for-the-badge&logo=renovate&logoColor=white&label=Renovate%20Operator) ![Dynamic Regex Badge](https://img.shields.io/badge/dynamic/regex?url=https%3A%2F%2Fraw.githubusercontent.com%2FPeej11%2Fhomelab%2Frefs%2Fheads%2Fmain%2Fkubernetes%2Fapps%2Frenovate-operator%2Fconfig%2Frenovatejob.yaml&search=ghcr.io%5C%2Frenovatebot%5C%2Frenovate%3A(%5Cd%2B%5C.%5Cd%2B%5C.%5Cd%2B)%40sha256%3A&replace=%241&style=for-the-badge&logo=renovate&logoColor=white&label=Renovate)  
![Dynamic YAML Badge](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fraw.githubusercontent.com%2FPeej11%2Fhomelab%2Frefs%2Fheads%2Fmain%2Fkubernetes%2Fapps%2Fflux-system%2Fflux-operator%2Fapp%2Focirepository.yaml&query=spec.ref.tag&style=for-the-badge&logo=flux&logoColor=white&label=Flux%20Operator) ![Dynamic YAML Badge](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fraw.githubusercontent.com%2FPeej11%2Fhomelab%2Frefs%2Fheads%2Fmain%2Fkubernetes%2Fapps%2Fkube-system%2Fcilium%2Fapp%2Focirepository.yaml&query=spec.ref.tag&style=for-the-badge&logo=cilium&logoColor=white&label=Cilium) ![Dynamic Regex Badge](https://img.shields.io/badge/dynamic/regex?url=https%3A%2F%2Fraw.githubusercontent.com%2FPeej11%2Fhomelab%2Frefs%2Fheads%2Fmain%2Fkubernetes%2Fapps%2Frook-ceph%2Fapp%2Fhr.yaml&search=(%5Cd%2B%5C.%5Cd%2B%5C.%5Cd%2B)&style=for-the-badge&logo=rook&logoColor=white&label=Rook) ![Dynamic Regex Badge](https://img.shields.io/badge/dynamic/regex?url=https%3A%2F%2Fraw.githubusercontent.com%2FPeej11%2Fhomelab%2Frefs%2Fheads%2Fmain%2Fkubernetes%2Fapps%2Frook-ceph-config%2Fapp%2Fceph.yaml&search=(%5Cd%2B%5C.%5Cd%2B%5C.%5Cd%2B)&style=for-the-badge&logo=ceph&logoColor=white&label=Ceph)

</div>

## 🛠️ Tools

| Tool                                     | Purpose                                                                          |
|------------------------------------------|----------------------------------------------------------------------------------|
| [Flux](https://fluxcd.io/flux/)          | Operator to manage your K8S cluster based any number of sources including GitHub |
| [Renovate](https://docs.renovatebot.com) | Tool to automate dependency updates                                              |
| [SOPS](https://github.com/getsops/sops)  | K8S secrets and configmap manager to encrypt secrets with GnuPG for storage      |

<h2>
    <details>
        <summary>🖥️ Cluster / Nodes</summary>
        <img src="./res/mini-rack.jpg" align="center" width="300px" alt="rack"/>
        <img src="./res/storage-gpu.jpg" align="center" width="300px" alt="rack"/>
    </details>
</h2>

| System               | RAM   | Storage          | Role      | OS         |
|----------------------|-------|------------------|-----------|------------|
| Raspberry Pi         | 8GB   | 128GB NVMe SSD   | Dashboard | FullPageOS |
| Radxa Rock 5B        | 32GB  | 1TB NVMe SSD     | Master    | Talos      |
| Lenovo ThinkCentre   | 32GB  | 1TB NVMe SSD     | Master    | Talos      |
| Lenovo ThinkCentre   | 32GB  | 1TB NVMe SSD     | Master    | Talos      |
| Lenovo ThinkCentre   | 32GB  | 1TB NVMe SSD     | Worker    | Talos      |
| Lenovo ThinkCentre   | 32GB  | 2TB NVMe SSD     | Worker    | Talos      |
| Lenovo ThinkCentre   | 32GB  | 2TB NVMe SSD     | Worker    | Talos      |
| AOOSTAR WTR MAX      | 64GB  | 6x 16TB SATA HDD | Worker    | Talos      |
| Minisforum MS-S1 Max | 128GB | 2TB NVMe SSD     | Worker    | Talos      |


## 📦 Storage

| System                 | RAM   | Storage             | OS            |
|------------------------|-------|---------------------|---------------|
| Supermicro 6028U-TR4T+ | 128GB | 12 x 8TB HDD RAIDZ3 | TrueNAS Scale |


<h2>
    <details>
        <summary>🛜 Network</summary>
        <img src="./res/network.jpg" align="center" width="300px" alt="rack"/>
    </details>
</h2> 

| Vendor   | Model             | Function                                        |
|----------|-------------------|-------------------------------------------------|
| Ubiquiti | Dream Machine Pro | Primary Router, Camera Storage, Network Manager |
| Ubiquiti | US-48-500W        | Rack switch with PoE and 10G SFP+               |
| Ubiquiti | U7-Pro            | Wireless Access Point                           |
| Ubiquiti | U7-Pro Wall       | Wireless Access Point                           |
| Ubiquiti | U7-Pro Wall       | Wireless Access Point                           |


## ☁️ Cloud Services

| Service                                              | Use                                        | Cost            |
|------------------------------------------------------|--------------------------------------------|-----------------|
| [Backblaze](https://www.backblaze.com/cloud-storage) | Offsite S3 storage for important files     | ~$100/yr        |
| [Bitwarden](https://bitwarden.com)                   | Password management                        | Free            |
| [Cloudflare](https://www.cloudflare.com/)            | Domains and DNS management                 | ~$70/yr         |
| [GitHub](https://github.com/)                        | Hosting this repo and CI/CD                | Free            |
| [Let's Encrypt](https://letsencrypt.org/)            | Issuing SSL Certificates with Cert Manager | Free            |
| [UniFi Site Manager](https://unifi.ui.com)           | UniFi External Access Management           | Free            |
|                                                      |                                            | Total: ~$170/yr |
