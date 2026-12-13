# Remote access: why Tailscale and not port forwarding

There are two common ways to reach a home server from outside:

| | Port forwarding + public domain | Tailscale (WireGuard VPN) |
|---|---|---|
| Ports opened on the router | 80 and 443 | **None** |
| Who can reach the server | Anyone on the Internet (bots scan constantly) | Only my own devices, logged in to my tailnet |
| Needs a domain / dynamic DNS | Yes | No (`<machine>.<tailnet>.ts.net`) |
| HTTPS certificate | Let's Encrypt (certbot) | Issued by Tailscale (`tailscale cert`), also Let's Encrypt |
| Works behind CGNAT (some ISPs) | No | Yes |

For a personal media server, nobody outside my devices needs access, so **not publishing it at all** is the safest option.

## How it works here

1. `install/04-tailscale.sh` installs Tailscale and logs the Pi in to the tailnet.
2. MagicDNS and HTTPS Certificates are enabled in the Tailscale admin console.
3. `scripts/renew-cert.sh` runs `tailscale cert` and stores the certificate in `CERT_DIR`.
4. `scripts/deploy-nginx.sh` sees the certificate and enables the HTTPS site.
5. A systemd timer (`tailscale-cert-renew.timer`) renews it every month.
6. `ufw` trusts the `tailscale0` interface, so VPN traffic reaches Nginx while the router stays closed.

## If I ever need public access

Open ports 80/443 on the router, point a domain to the home IP and replace step 3 with `certbot --nginx`. The Nginx templates would stay the same apart from the certificate paths.
