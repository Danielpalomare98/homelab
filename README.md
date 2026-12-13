# 🏠 Homelab – Raspberry Pi 5 media server

![CI](https://github.com/Danielpalomare98/homelab/actions/workflows/ci.yml/badge.svg)

My self-hosted home server, documented and automated as code. A **Raspberry Pi 5** running **Debian 12** serves **Jellyfin** (media server) behind an **Nginx reverse proxy**, reachable securely from anywhere through a **Tailscale VPN with HTTPS**, without opening any port on the home router.

Everything is installed with Bash scripts, so the whole server can be rebuilt from a clean Debian in a few commands.

## Architecture

```mermaid
flowchart LR
    subgraph Internet
        P[📱 Phone / laptop<br/>with Tailscale]
    end
    subgraph Home["Home network (LAN)"]
        L[💻 PC on the LAN]
        subgraph Pi["Raspberry Pi 5 · Debian 12"]
            FW[ufw firewall]
            N[Nginx<br/>:80 / :443]
            J[Jellyfin<br/>127.0.0.1:8096]
        end
    end
    P -- "HTTPS · WireGuard tunnel (tailscale0)" --> FW
    L -- "HTTP :80" --> FW
    FW --> N
    N -- "reverse proxy" --> J
```

| Component | Role |
|---|---|
| **Nginx** | Reverse proxy: single entry point, HTTPS, security headers, WebSocket support |
| **Jellyfin** | Media server. Not exposed directly: only reachable through Nginx |
| **Tailscale** | WireGuard-based VPN for remote access + trusted HTTPS certificate (`*.ts.net`) |
| **ufw** | Firewall: deny by default, SSH/RDP/web only from the LAN or the VPN |
| **systemd timer** | Renews the HTTPS certificate every month |
| **unattended-upgrades** | Automatic security updates |

More detail in [docs/architecture.md](docs/architecture.md).

## Features

- 🔒 **No open ports on the router**: remote access only through the VPN ([why](docs/remote-access.md))
- 🔐 **HTTPS** with a valid certificate, automatic HTTP → HTTPS redirect and HSTS
- 🧱 **Firewall** with a deny-by-default policy
- ♻️ **Safe deploys**: Nginx config is rendered from templates, checked with `nginx -t` and rolled back automatically if it fails
- 🩺 **Health check** script for services, endpoints, CPU temperature, disk and memory
- ✅ **CI with GitHub Actions**: ShellCheck on every script and `nginx -t` on the rendered config

## Repository structure

```
homelab/
├── setup.sh                      # Runs all install steps in order
├── .env.example                  # Settings template (copy to .env)
├── install/
│   ├── lib.sh                    # Shared helpers (logging, .env loading)
│   ├── 01-base.sh                # Updates, firewall, automatic security updates
│   ├── 02-jellyfin.sh            # Jellyfin from the official APT repository
│   ├── 03-nginx.sh               # Nginx reverse proxy (replaces Apache)
│   └── 04-tailscale.sh           # VPN + HTTPS certificate + renewal timer
├── nginx/
│   ├── conf.d/                   # WebSocket map
│   ├── snippets/                 # Proxy, TLS and security header settings
│   └── sites-available/          # Site templates (LAN and Tailscale)
├── scripts/
│   ├── deploy-nginx.sh           # Render templates → nginx -t → reload (or roll back)
│   ├── renew-cert.sh             # Get/renew the Tailscale certificate
│   └── healthcheck.sh            # Status of the whole server
├── systemd/                      # Monthly certificate renewal timer
├── docs/                         # Architecture, remote access, troubleshooting
└── .github/workflows/ci.yml      # ShellCheck + Nginx validation
```

## Quick start

Requirements: Raspberry Pi with Debian 12 (Bookworm), SSH access and a free [Tailscale](https://tailscale.com) account.

```bash
git clone https://github.com/Danielpalomare98/homelab.git
cd homelab
cp .env.example .env
nano .env               # set your LAN subnet and names
sudo ./setup.sh         # or run the steps in install/ one by one
```

Then:

1. Open Jellyfin at `http://<LAN_SERVER_NAME>` and finish its setup wizard.
2. In Jellyfin → *Dashboard → Networking → Known proxies*, add `127.0.0.1` so it sees the real client IPs.
3. From any device with Tailscale: `https://<TS_HOSTNAME>`.

Check everything is fine at any time:

```bash
sudo ./scripts/healthcheck.sh
```

## Security notes

- Real values live in `.env`, which is **git-ignored**. Only `.env.example` is committed.
- Certificates and keys are never committed (`*.key`, `*.crt`, `*.pem` are ignored).
- Jellyfin listens on `8096`, but the firewall does not open that port: all traffic goes through Nginx.

## Roadmap

- [ ] Monitoring dashboard with Prometheus + Grafana
- [ ] Automatic backups of the Jellyfin configuration (rsync + systemd timer)
- [ ] Migrate services to Docker Compose
- [ ] Provision the whole server with Ansible

## What I learned

Reverse proxies and the headers a backend needs behind one, TLS certificates and HSTS, WireGuard-based VPNs vs. port forwarding, firewall design with ufw, systemd services and timers, writing defensive Bash (`set -euo pipefail`, idempotent steps, rollback) and validating infrastructure code in CI.

## License

[MIT](LICENSE)
