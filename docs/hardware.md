# Hardware

| | |
|---|---|
| **Server** | HP Z420 workstation, Ubuntu 26.04 LTS |
| **CPU** | Intel Xeon E5-1607 (4 cores; memory runs at 1066 MT/s) |
| **RAM** | 16 GB DDR3 (4 × 4 GB), upgraded from 6 GB |
| **Storage** | 128 GB SSD (OS + databases) · 3 × 1 TB HDD (`/data`, `/data2`, `/data3`) |
| **Display** | One monitor, used as an always-on status screen |
| **Network** | Wired, home LAN only. Nothing is exposed to the internet. |

## RAM upgrade

With two Immich stacks running on the original 6 GB (4 GB + 2 GB), only about
1.3 GB was left free, which left no room to add monitoring.

- I checked the installed modules with `sudo dmidecode -t memory` before buying anything,
  to confirm the type (DDR3 ECC unbuffered) and the free slots (8 in total).
- The CPU caps memory at 1066 MT/s, so faster 1333 modules are fine but don't run any faster.
- Plain non-ECC desktop RAM didn't work in this board: it wouldn't boot headless, so I removed it.
- **Result:** 4 × 4 GB = 16 GB. With all Immich containers, Uptime Kuma and Portainer
  running, about 11 GB is free.

**Next:** the board takes up to 8 sticks, so there is room to grow for a
Kubernetes (k3s) lab or Prometheus/Grafana later.
