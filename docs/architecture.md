# Architecture

## Request flow

```mermaid
sequenceDiagram
    participant C as Client (Tailscale)
    participant T as tailscale0 + ufw
    participant N as Nginx :443
    participant J as Jellyfin 127.0.0.1:8096
    C->>T: HTTPS request (inside the WireGuard tunnel)
    T->>N: allowed (trusted VPN interface)
    N->>N: TLS termination with the *.ts.net certificate
    N->>J: HTTP + X-Forwarded-* headers
    J-->>N: response (video streamed, not buffered)
    N-->>C: HTTPS response + security headers
```

## Design decisions

| Decision | Why |
|---|---|
| **Nginx in front of Jellyfin** | One entry point for HTTPS, headers and future services. Jellyfin is not exposed directly. |
| **Nginx instead of Apache** | Lighter on a Raspberry Pi and the most common reverse proxy in production. Apache is only disabled, not removed. |
| **Packages with `apt`, not Docker** | Fewer moving parts on a small server and official packages for Debian on arm64. Docker is on the roadmap. |
| **Tailscale instead of opening ports** | Nothing is published to the Internet, so there is no public attack surface. See [remote-access.md](remote-access.md). |
| **Templates + `envsubst`** | The same config works for any network: only `.env` changes. Only our own variables are replaced, so Nginx variables like `$host` stay intact. |
| **`nginx -t` before every reload, with rollback** | A typo never takes the server down. |
| **`proxy_buffering off`** | Video is streamed straight to the client instead of being stored by Nginx first. |
| **WebSocket map for `/socket`** | Jellyfin uses WebSockets for live updates (playback sync, notifications). |

## Ports

| Port | Service | Reachable from |
|---|---|---|
| 22 | SSH | LAN, Tailscale |
| 80 | Nginx (HTTP) | LAN, Tailscale (redirects to HTTPS for the Tailscale name) |
| 443 | Nginx (HTTPS) | LAN, Tailscale |
| 3389 | RDP (optional) | LAN, Tailscale |
| 8096 | Jellyfin | **Only localhost** (through Nginx) |
