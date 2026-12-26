<div align="center">

# pi-bootstrap

**One-command DevOps bootstrap & terminal-first monitoring toolkit for Raspberry Pi OS Lite.**

Turn a freshly flashed Raspberry Pi into a hardened, Docker-ready, observable edge server — fully manageable over SSH, with an optional Prometheus + Grafana web stack.

[![Platform](https://img.shields.io/badge/platform-Raspberry%20Pi%20OS%20Lite%20(ARM64)-C51A4A?logo=raspberrypi&logoColor=white)](#profiles)
[![Shell](https://img.shields.io/badge/automation-Bash-4EAA25?logo=gnubash&logoColor=white)](#architecture)
[![Docker](https://img.shields.io/badge/containers-Docker%20Compose-2496ED?logo=docker&logoColor=white)](#containers--custom-apps)
[![Observability](https://img.shields.io/badge/monitoring-Prometheus%20%2B%20Grafana-F46800?logo=grafana&logoColor=white)](#profiles)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](./LICENSE)

</div>

---

## Highlights

- **Terminal-first (`pi-ctl`)** — interactive SSH menu, live system & temperature monitor, per-container resource/log dashboard, and quick container launcher with zero browser required.
- **Idempotent modular provisioning** — OS tuning, UFW firewall, Fail2ban, unattended security updates, safe SSH key-only hardening, and Docker setup in clean numbered scripts.
- **SD-card friendly by default** — caps `systemd-journald` (100 MB), enforces Docker JSON log rotation (`10m × 3`), and bounds Prometheus retention (`14d` / `2GB`).
- **Two ready-to-use profiles** — **`lite`** (low-RAM terminal setup for Pi OS Lite) and **`full`** (adds auto-provisioned Grafana dashboards, Prometheus, Node Exporter, cAdvisor, Uptime Kuma, and optional Caddy HTTPS proxy).

---

## Terminal Preview (`pi-ctl`)

```text
════════════════════════════════════════════════════════════
 pi-bootstrap  │  raspberrypi (aarch64)  │  IP: 192.168.1.42
════════════════════════════════════════════════════════════
  Uptime : 14 days, 6 hours, 12 minutes
  Load   : 0.24, 0.19, 0.15
  Temp   : 46.2°C
  CPU    : [███░░░░░░░░░░░░░░░░░]  16%
  RAM    : [██████░░░░░░░░░░░░░░]  31%  (620 / 1998 MB)
  Disk / : [█████░░░░░░░░░░░░░░░]  26%  (7.4G / 29G)
  Sec    : UFW: active  |  Fail2ban: active
  Docker : 2 running (2 total)
════════════════════════════════════════════════════════════
```

Per-container live monitor (`pi-ctl watch-container`):

```text
● CONTAINER MONITOR: web  (every 2s | 16:57:38 | [q] or [Ctrl+C] to return)
════════════════════════════════════════════════════════════════════════
  Name     : web  (nginx:alpine)
  State    : running  (Up 12 minutes | restarts: 0)
  Network  : IP: 172.18.0.2  |  Ports: 0.0.0.0:8089->80/tcp
  CPU / Mem: 0.00%  |  3.31MiB / 1.91GiB (0.17%)  |  PIDs: 3
  I/O      : Net: 1.11kB / 126B  |  Block: 53.2kB / 12.3kB
────────────────────────────────────────────────────────────────────────
  Recent Logs (last 12 lines):
  192.168.1.10 - - [26/Dec/2026:16:57:35 +0000] "GET / HTTP/1.1" 200 615
════════════════════════════════════════════════════════════════════════
```

---

## Architecture

```mermaid
flowchart LR
    A["Fresh Raspberry Pi OS Lite"] --> B["bootstrap.sh (Wizard & Profiles)"]
    B --> C["01-system.sh (CLI, pi-ctl, MOTD)"]
    B --> D["02-security.sh (UFW, Fail2ban, SSH)"]
    B --> E["03-docker.sh (Docker, Logs, pi_net)"]
    B --> F["04-stacks.sh (Docker Compose)"]

    C --> G["Lite Mode: pi-ctl + btop + ncdu"]
    F --> H["Full Mode: Prometheus + Grafana + Uptime Kuma"]
```

---

## Profiles

| Profile | Target hardware | Included components |
| --- | --- | --- |
| **`lite`** *(default)* | Raspberry Pi OS Lite (Pi Zero 2 W / Pi 3 / Pi 4 / Pi 5) | `pi-ctl` TUI & container hub, `btop`, `htop`, `ncdu`, `tmux`, SSH login MOTD, UFW + Fail2ban + auto-updates, optional Docker Engine |
| **`full`** | Pi 4 / Pi 5 with extra RAM | Everything in `lite` **+** Prometheus, Node Exporter, cAdvisor, auto-provisioned Grafana (*Raspberry Pi Overview* dashboard), Uptime Kuma, optional Caddy reverse proxy |

---

## Quickstart

Flash **Raspberry Pi OS Lite (64-bit)** with SSH enabled via Raspberry Pi Imager, SSH into the Pi, and run:

```bash
git clone https://github.com/23sdd/pi-bootstrap.git
cd pi-bootstrap
sudo ./bootstrap.sh
```

On first run, an **interactive terminal wizard** configures `.env` and starts provisioning automatically.

Non-interactive presets:

```bash
sudo ./bootstrap.sh --profile lite   # Terminal-only setup (minimal RAM)
sudo ./bootstrap.sh --profile full   # Terminal tools + Prometheus/Grafana/Uptime Kuma
```

---

## Terminal CLI (`pi-ctl`)

Installed globally at `/usr/local/bin/pi-ctl` (and shows a compact health card automatically on every SSH login):

| Command | Description |
| --- | --- |
| `pi-ctl` | Open interactive terminal menu |
| `pi-ctl status` | Snapshot of CPU, RAM, disk, CPU temp & throttling, security, Docker |
| `pi-ctl watch` | Live auto-refreshing system dashboard + top CPU processes |
| `pi-ctl top` | Interactive terminal graphs (`btop`, fallback to `htop`) |
| `pi-ctl disk` | Interactive disk space analyzer (`ncdu`) |
| `pi-ctl containers` | **Containers Hub** — launch, start/stop, shell, logs & live monitoring |
| `pi-ctl docker-watch` | Live CPU / RAM / Net I/O dashboard for all running containers |
| `pi-ctl watch-container [name]` | Live stats + tailing logs for a single container |
| `pi-ctl run` | Quick-launch a new container attached to `pi_net` |
| `pi-ctl apps` | Deploy & manage custom Compose apps from `./apps/` |
| `pi-ctl stacks <up\|down\|status\|update>` | Control built-in monitoring / uptime / proxy stacks |

---

## Containers & Custom Apps

Drop any self-hosted Docker Compose project under [`apps/`](./apps/README.md) (for example [`apps/example-web/docker-compose.yml`](./apps/example-web/docker-compose.yml)) and attach it to the shared `pi_net` network — it immediately becomes manageable from `pi-ctl apps` and observable from `pi-ctl containers`.

---

## Repository Structure

```text
pi-bootstrap/
├── bootstrap.sh          # Main idempotent entrypoint + interactive wizard
├── .env.example          # Single configuration template
├── bin/
│   └── pi-ctl            # Terminal monitoring CLI, Containers Hub & SSH menu
├── scripts/
│   ├── lib.sh            # Shared helpers and logging
│   ├── 01-system.sh      # Base OS, terminal tools, pi-ctl install, SSH MOTD
│   ├── 02-security.sh    # UFW firewall, Fail2ban, unattended-upgrades, SSH hardening
│   ├── 03-docker.sh      # Docker Engine, Compose plugin, log rotation, pi_net
│   └── 04-stacks.sh      # Lifecycle manager for enabled Docker stacks
├── stacks/
│   ├── monitoring/       # Prometheus + Node Exporter + cAdvisor + Grafana (auto-provisioned)
│   ├── uptime/           # Uptime Kuma
│   └── proxy/            # Caddy reverse proxy
└── apps/
    └── example-web/      # Starter template for custom self-hosted Compose services
```

---

## Roadmap

- [ ] Optional **Tailscale** module for zero-port-forwarding private remote access
- [ ] Built-in **Telegram / webhook alerts** for CPU overheating (>75°C) and low disk space in `lite` mode
- [ ] Automated **Docker volume backup** script (`restic` / `rsync`)
- [ ] **GitHub Actions CI** (`shellcheck` + Compose/JSON validation on every push)

---

## Notes for Raspberry Pi

- **cAdvisor container memory metrics:** if memory stats appear empty on older Pi OS kernels, append `cgroup_memory=1 cgroup_enable=memory` to `/boot/firmware/cmdline.txt` (or `/boot/cmdline.txt`) and reboot.
- **Safe SSH hardening:** copy your SSH key first (`ssh-copy-id user@<pi-ip>`), then set `ENABLE_SSH_HARDENING=true` in `.env` and re-run `sudo ./bootstrap.sh` — the script verifies a non-empty `authorized_keys` file before disabling password auth.
