# Homelab Architecture

## Overview

This homelab stack provides a complete self-hosted infrastructure with security-first design.

## Network Diagram

```
┌─────────────────────────────────────────────────────────────────────────┐
│                              INTERNET                                    │
└───────────────────────────────────┬─────────────────────────────────────┘
                                    │
                    ┌───────────────▼───────────────┐
                    │      CLOUDFLARE TUNNEL        │
                    │   (Zero Trust Access)         │
                    └───────────────┬───────────────┘
                                    │
┌───────────────────────────────────▼─────────────────────────────────────┐
│                           DOCKER HOST                                    │
│  ┌─────────────────────────────────────────────────────────────────┐   │
│  │                      TRAEFIK (Reverse Proxy)                     │   │
│  │  - Automatic HTTPS        - Service Discovery                    │   │
│  │  - Middleware Chains      - Metrics Endpoint                     │   │
│  └─────────────────────────────────┬───────────────────────────────┘   │
│                                    │                                     │
│  ┌─────────────────────────────────▼───────────────────────────────┐   │
│  │                        DOCKER NETWORKS                           │   │
│  │  ┌─────────────┐  ┌──────────────┐  ┌────────────────────────┐  │   │
│  │  │ traefik-net │  │ persistence  │  │     monitoring-net     │  │   │
│  │  │  (public)   │  │     -net     │  │      (internal)        │  │   │
│  │  └─────────────┘  └──────────────┘  └────────────────────────┘  │   │
│  └─────────────────────────────────────────────────────────────────┘   │
│                                                                          │
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐      │
│  │   CORE STACK     │  │ PERSISTENCE STACK│  │ MONITORING STACK │      │
│  │  - Traefik       │  │  - PostgreSQL    │  │  - Prometheus    │      │
│  │  - Cloudflared   │  │  - Redis         │  │  - Grafana       │      │
│  │  - Socket Proxy  │  │                  │  │  - Loki          │      │
│  └──────────────────┘  └──────────────────┘  │  - Uptime Kuma   │      │
│                                              └──────────────────┘      │
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐      │
│  │  PHOTOS STACK    │  │PRODUCTIVITY STACK│  │  SECURITY STACK  │      │
│  │  - Immich        │  │  - Paperless-ngx │  │  - Vaultwarden   │      │
│  │  - ML Service    │  │  - Nextcloud     │  │                  │      │
│  └──────────────────┘  └──────────────────┘  └──────────────────┘      │
│                                                                          │
└──────────────────────────────────────────────────────────────────────────┘
```

## Service Dependency Map

```
                           ┌─────────────┐
                           │    Core     │
                           │   Stack     │
                           └──────┬──────┘
                                  │
                    ┌─────────────┼─────────────┐
                    │             │             │
                    ▼             ▼             ▼
            ┌───────────┐ ┌───────────┐ ┌───────────┐
            │Persistence│ │Monitoring │ │ Security  │
            │   Stack   │ │   Stack   │ │   Stack   │
            └─────┬─────┘ └───────────┘ └───────────┘
                  │
        ┌─────────┼─────────┐
        │         │         │
        ▼         ▼         ▼
   ┌────────┐ ┌────────┐ ┌────────┐
   │ Photos │ │Product-│ │Security│
   │ Stack  │ │ivity   │ │ Stack  │
   └────────┘ └────────┘ └────────┘
```

### Dependency Order

1. **Core** - Must start first (provides networking)
2. **Persistence** - Databases for other services
3. **Everything else** - Can start in parallel after above

## Docker Network Topology

| Network | Type | Purpose | Connected Services |
|---------|------|---------|-------------------|
| `traefik-net` | Bridge | Public-facing services | Traefik, all web services |
| `persistence-net` | Bridge | Database access | PostgreSQL, Redis, consumers |
| `monitoring-net` | Bridge | Metrics collection | Prometheus, exporters |
| `internal-net` | Internal | Docker API proxy | Socket proxy, Traefik |
| `immich-net` | Bridge | Immich internal | Immich server/ML |
| `productivity-net` | Bridge | Doc management | Paperless, Tika, Gotenberg |

## Data Flow

### HTTP Request Flow

```
User Request
     │
     ▼
Cloudflare (CDN/WAF)
     │
     ▼ (encrypted tunnel)
Cloudflared Container
     │
     ▼ (internal HTTP)
Traefik Reverse Proxy
     │
     ├── Route matching (Host header)
     ├── Middleware (auth, headers, rate-limit)
     │
     ▼
Target Service Container
```

### Log Collection Flow

```
Container stdout/stderr
     │
     ▼
Docker JSON Log Driver
     │
     ▼ (/var/lib/docker/containers)
Promtail (file tail)
     │
     ▼ (push)
Loki (storage)
     │
     ▼ (query)
Grafana (visualization)
```

### Metrics Collection Flow

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│ Node        │     │ cAdvisor    │     │ Application │
│ Exporter    │     │ (containers)│     │ Metrics     │
└──────┬──────┘     └──────┬──────┘     └──────┬──────┘
       │                   │                   │
       └───────────────────┼───────────────────┘
                           │
                           ▼ (scrape)
                    ┌─────────────┐
                    │ Prometheus  │
                    └──────┬──────┘
                           │
                           ▼ (query)
                    ┌─────────────┐
                    │  Grafana    │
                    └─────────────┘
```

## Security Layers

### Defense in Depth

```
┌────────────────────────────────────────────────────────────┐
│ Layer 1: Cloudflare                                        │
│   - DDoS protection    - WAF rules                        │
│   - Bot management     - SSL termination                   │
└────────────────────────────────────────────────────────────┘
                              │
┌────────────────────────────────────────────────────────────┐
│ Layer 2: Traefik                                           │
│   - Rate limiting      - IP allowlists                     │
│   - Security headers   - Authentication middleware         │
└────────────────────────────────────────────────────────────┘
                              │
┌────────────────────────────────────────────────────────────┐
│ Layer 3: Containers                                        │
│   - Read-only filesystems   - Dropped capabilities         │
│   - Non-root users          - No-new-privileges            │
│   - Network isolation       - Resource limits              │
└────────────────────────────────────────────────────────────┘
                              │
┌────────────────────────────────────────────────────────────┐
│ Layer 4: Host                                              │
│   - Firewall (UFW)     - Fail2ban                         │
│   - SSH hardening      - Automatic updates                 │
└────────────────────────────────────────────────────────────┘
```

## Storage Architecture

```
/srv/docker/                    # Docker data root
├── volumes/                    # Named volumes
│   ├── postgres_data/
│   ├── redis_data/
│   ├── grafana_data/
│   └── ...
│
/srv/data/                      # Application data
├── photos/                     # Immich uploads
├── documents/                  # Paperless documents
├── nextcloud/                  # Nextcloud files
└── backups/                    # Backup destination

/mnt/nas/                       # Network storage (optional)
├── media/
└── archives/
```

## Port Mappings

### Localhost Only (SSH tunnel required)

| Port | Service | Notes |
|------|---------|-------|
| 8080 | Traefik Dashboard | Admin UI |
| 9090 | Prometheus | No auth by default |
| 3001 | Grafana | Has its own auth |
| 9000 | Portainer | Has its own auth |
| 8000 | Paperless | Has its own auth |
| 2283 | Immich | Has its own auth |

### Public (via Cloudflare)

All public services are exposed through Cloudflare Tunnel on standard HTTPS (443).

## Scaling Considerations

### Horizontal Scaling

For multi-host deployments:
- Replace Docker Compose with Docker Swarm or Kubernetes
- Use external PostgreSQL/Redis (managed or clustered)
- Add load balancer in front of Traefik instances

### Vertical Scaling

| Service | CPU | RAM | Disk |
|---------|-----|-----|------|
| Core | 0.5 | 512MB | 1GB |
| Persistence | 1 | 2GB | 50GB+ |
| Monitoring | 1 | 2GB | 50GB+ |
| Photos (w/ ML) | 2+ | 4GB+ | 500GB+ |
| Productivity | 1 | 2GB | 100GB+ |

## Backup Strategy

See [BACKUP-RESTORE.md](./BACKUP-RESTORE.md) for detailed procedures.

Quick summary:
1. **Daily**: Database dumps (PostgreSQL)
2. **Daily**: Document/photo incremental sync
3. **Weekly**: Full configuration backup
4. **Monthly**: Test restore procedure
