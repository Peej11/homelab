---
apiVersion: v1alpha1
kind: LinkConfig
name: ethSel0
$patch: delete
---
apiVersion: v1alpha1
kind: BondConfig
name: bond0
hardwareAddr: 38:05:25:31:a6:88
links:
  - enp97s0
  - enp98s0
bondMode: 802.3ad
miimon: 100
xmitHashPolicy: layer3+4
lacpRate: fast
mtu: 1500
addresses:
  - address: {{ .Node.IP }}/{{ .Data.prefix }}
routes:
  - gateway: {{ .Data.gateway }}
