# Troubleshooting

| Problem | Likely cause | Fix |
|---|---|---|
| `502 Bad Gateway` | Jellyfin is stopped | `sudo systemctl status jellyfin` → `sudo systemctl restart jellyfin` |
| `nginx: [emerg] bind() to 0.0.0.0:80 failed` | Apache still uses port 80 | `sudo systemctl disable --now apache2` |
| Jellyfin shows every client as `127.0.0.1` | Proxy not trusted | Jellyfin → Dashboard → Networking → Known proxies: `127.0.0.1` |
| Playback progress / sync not updating | WebSocket not proxied | Check that `/etc/nginx/conf.d/websocket-map.conf` exists, then `sudo ./scripts/deploy-nginx.sh` |
| `tailscale cert` fails | HTTPS certificates not enabled | Enable MagicDNS and HTTPS in the Tailscale admin console (DNS page) |
| Browser warns about the certificate on the LAN | The certificate is for the `*.ts.net` name | Use `http://<LAN_SERVER_NAME>` at home, or the Tailscale name from anywhere |
| Locked out of SSH after enabling ufw | `LAN_SUBNET` in `.env` does not match your network | Connect a screen/keyboard, `sudo ufw disable`, fix `.env`, run `install/01-base.sh` again |

## Useful commands

```bash
sudo ./scripts/healthcheck.sh             # overall status
sudo nginx -t                             # check the Nginx config
sudo journalctl -u nginx -u jellyfin -e   # recent logs
sudo ufw status numbered                  # firewall rules
tailscale status                          # VPN peers
systemctl list-timers tailscale-cert-renew.timer
```
