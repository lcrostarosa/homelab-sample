# Core Stack

Provides the foundational infrastructure for all other stacks:
- **Traefik v3** - Reverse proxy with automatic HTTPS and service discovery
- **Cloudflared** - Secure tunnel to Cloudflare (no port forwarding needed)
- **Docker Socket Proxy** - Secure, read-only Docker API access

## Prerequisites

- Docker and Docker Compose installed
- Cloudflare account with a domain configured
- Cloudflare Tunnel created (get token from Zero Trust dashboard)

## Quick Start

1. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

2. Edit `.env` with your values:
   - Set your `DOMAIN`
   - Add your `CLOUDFLARE_TUNNEL_TOKEN`

3. Start the stack:
   ```bash
   docker compose up -d
   ```

## Services

| Service | Port | Purpose |
|---------|------|---------|
| Traefik | 80, 443, 8080 (localhost) | Reverse proxy & dashboard |
| Cloudflared | - | Cloudflare tunnel |
| Docker Socket Proxy | 2375 (internal) | Secure Docker API |

## Networks Created

This stack creates the following networks for other stacks to use:

| Network | Type | Purpose |
|---------|------|---------|
| `traefik-net` | Bridge | Services that need Traefik routing |
| `internal-net` | Internal | Internal services (no external access) |

## Configuration

### Traefik Configuration

The `traefik/` directory contains:
- `traefik.yml` - Main Traefik configuration
- `dynamic/` - Dynamic configuration files (middlewares, routers, etc.)

### Adding Services

Other stacks connect to Traefik by:
1. Joining the `traefik-net` network (external: true)
2. Adding Traefik labels:
   ```yaml
   labels:
     - "traefik.enable=true"
     - "traefik.http.routers.myservice.rule=Host(`myservice.${DOMAIN}`)"
     - "traefik.http.routers.myservice.entrypoints=websecure"
     - "traefik.http.routers.myservice.tls=true"
   ```

## Traefik Dashboard

Access the dashboard at `http://localhost:8080` (SSH tunnel recommended for remote access):

```bash
ssh -L 8080:localhost:8080 user@your-server
```

Or via Cloudflare: `https://traefik.yourdomain.com` (with auth middleware)

## Security Notes

- Docker socket is never directly exposed
- All capabilities dropped except what's required
- Read-only filesystems where possible
- Dashboard restricted to localhost by default
- Cloudflared runs as non-root user

## Troubleshooting

### Tunnel not connecting
- Verify your tunnel token is correct
- Check Cloudflare Zero Trust dashboard for tunnel status
- View logs: `docker compose logs cloudflared`

### Services not appearing in Traefik
- Ensure service is on `traefik-net` network
- Check `traefik.enable=true` label exists
- View Traefik logs: `docker compose logs traefik`
