# Adding New Services

Step-by-step guide for adding new services to your homelab.

## Overview

To add a new service:
1. Create service configuration
2. Connect to appropriate networks
3. Add Traefik labels for routing
4. Add DNS record (Cloudflare)
5. Test and deploy

## Step 1: Service Configuration

### Option A: Add to Existing Stack

Edit the appropriate stack's `docker-compose.yml`:

```yaml
# stacks/productivity/docker-compose.yml
services:
  # ... existing services ...
  
  my-new-service:
    image: myservice/myservice:latest
    container_name: my-new-service
    restart: unless-stopped
    environment:
      - TZ=${TIMEZONE:-America/Denver}
    volumes:
      - myservice_data:/data
    networks:
      - traefik-net
      - persistence-net  # if needs database
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.myservice.rule=Host(`myservice.${DOMAIN}`)"
      - "traefik.http.routers.myservice.entrypoints=websecure"
      - "traefik.http.routers.myservice.tls=true"

volumes:
  myservice_data:
```

### Option B: Create New Stack

Create a new stack directory:

```bash
mkdir -p stacks/mystack
```

Create `stacks/mystack/docker-compose.yml`:

```yaml
# =============================================================================
# My Stack - Description
# =============================================================================

services:
  my-service:
    image: myservice/myservice:latest
    container_name: my-service
    restart: unless-stopped
    cap_drop:
      - ALL
    cap_add:
      - CHOWN
      - SETUID
      - SETGID
    security_opt:
      - no-new-privileges:true
    environment:
      - TZ=${TIMEZONE:-America/Denver}
    volumes:
      - myservice_data:/data
    networks:
      - traefik-net
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.myservice.rule=Host(`myservice.${DOMAIN}`)"
      - "traefik.http.routers.myservice.entrypoints=websecure"
      - "traefik.http.routers.myservice.tls=true"
      - "traefik.http.services.myservice.loadbalancer.server.port=8080"

networks:
  traefik-net:
    external: true

volumes:
  myservice_data:
```

Create `stacks/mystack/.env.example`:

```bash
# My Stack Configuration
DOMAIN=example.com
TIMEZONE=America/Denver

# Service-specific
MY_SERVICE_PASSWORD=change-me
```

## Step 2: Network Configuration

### Available Networks

| Network | When to Use | How to Connect |
|---------|-------------|----------------|
| `traefik-net` | Web services needing public access | `external: true` |
| `persistence-net` | Services needing PostgreSQL/Redis | `external: true` |
| `monitoring-net` | Services exposing Prometheus metrics | `external: true` |
| `internal-net` | Internal-only services | `external: true` |

### Connect to External Network

```yaml
networks:
  traefik-net:
    external: true
  persistence-net:
    external: true
```

### Create Stack-Internal Network

```yaml
networks:
  mystack-internal:
    name: mystack-internal
    driver: bridge
```

## Step 3: Traefik Labels

### Basic HTTP Service

```yaml
labels:
  - "traefik.enable=true"
  - "traefik.http.routers.myservice.rule=Host(`myservice.${DOMAIN}`)"
  - "traefik.http.routers.myservice.entrypoints=websecure"
  - "traefik.http.routers.myservice.tls=true"
```

### With Custom Port

```yaml
labels:
  - "traefik.enable=true"
  - "traefik.http.routers.myservice.rule=Host(`myservice.${DOMAIN}`)"
  - "traefik.http.routers.myservice.entrypoints=websecure"
  - "traefik.http.routers.myservice.tls=true"
  - "traefik.http.services.myservice.loadbalancer.server.port=3000"
```

### With Middleware

```yaml
labels:
  - "traefik.enable=true"
  - "traefik.http.routers.myservice.rule=Host(`myservice.${DOMAIN}`)"
  - "traefik.http.routers.myservice.entrypoints=websecure"
  - "traefik.http.routers.myservice.tls=true"
  - "traefik.http.routers.myservice.middlewares=auth-chain@file"
```

### With Path Prefix

```yaml
labels:
  - "traefik.enable=true"
  - "traefik.http.routers.myservice.rule=Host(`${DOMAIN}`) && PathPrefix(`/myservice`)"
  - "traefik.http.routers.myservice.entrypoints=websecure"
  - "traefik.http.routers.myservice.tls=true"
  - "traefik.http.middlewares.myservice-strip.stripprefix.prefixes=/myservice"
  - "traefik.http.routers.myservice.middlewares=myservice-strip"
```

### WebSocket Support

```yaml
labels:
  # Regular HTTP
  - "traefik.http.routers.myservice.rule=Host(`myservice.${DOMAIN}`)"
  # WebSocket
  - "traefik.http.routers.myservice-ws.rule=Host(`myservice.${DOMAIN}`) && Path(`/ws`)"
  - "traefik.http.routers.myservice-ws.service=myservice-ws"
  - "traefik.http.services.myservice-ws.loadbalancer.server.port=8081"
```

## Step 4: Add DNS Record

### Using Terraform (Recommended)

Edit `terraform/cloudflare/terraform.tfvars`:

```hcl
services = {
  # ... existing services ...
  
  myservice = {
    subdomain   = "myservice"
    service_url = "http://traefik:80"
    enabled     = true
  }
}
```

Apply:
```bash
cd terraform/cloudflare
terraform plan
terraform apply
```

### Manual (Cloudflare Dashboard)

1. Go to Cloudflare Dashboard → Your Domain → DNS
2. Add CNAME record:
   - Name: `myservice`
   - Target: `<tunnel-id>.cfargotunnel.com`
   - Proxy: Enabled (orange cloud)

## Step 5: Database Setup

### Using Shared PostgreSQL

1. Add database to persistence stack init script:

```bash
# stacks/persistence/init-scripts/01-create-databases.sh
if [ -n "${MYSERVICE_DB_PASSWORD:-}" ]; then
    create_db_and_user "myservice" "myservice" "$MYSERVICE_DB_PASSWORD"
fi
```

2. Add environment variable to persistence `.env`:
```bash
MYSERVICE_DB_PASSWORD=secure-password
```

3. Configure service connection:
```yaml
environment:
  - DATABASE_URL=postgresql://myservice:${MYSERVICE_DB_PASSWORD}@postgres:5432/myservice
```

### Using SQLite (Simpler)

```yaml
volumes:
  - myservice_data:/data
environment:
  - DATABASE_URL=sqlite:///data/myservice.db
```

## Step 6: Deploy

```bash
# Navigate to stack
cd stacks/mystack

# Create .env from example
cp .env.example .env
# Edit .env with your values

# Start service
docker compose up -d

# Check logs
docker compose logs -f

# Verify Traefik sees it
curl http://localhost:8080/api/http/routers | jq
```

## Security Checklist

Before deploying, verify:

- [ ] **Container hardening**
  - `cap_drop: [ALL]` with specific `cap_add`
  - `security_opt: [no-new-privileges:true]`
  - `read_only: true` if possible
  - Non-root user if supported

- [ ] **Network isolation**
  - Only on networks it needs
  - No unnecessary port bindings

- [ ] **Secrets management**
  - Passwords in `.env`, not docker-compose
  - `.env` is in `.gitignore`

- [ ] **Authentication**
  - Service has its own auth, OR
  - Using Traefik auth middleware

## Common Patterns

### Service with Database + Redis

```yaml
services:
  myservice:
    image: myservice:latest
    environment:
      - DATABASE_URL=postgresql://myservice:${DB_PASSWORD}@postgres:5432/myservice
      - REDIS_URL=redis://:${REDIS_PASSWORD}@redis:6379
    networks:
      - traefik-net
      - persistence-net
```

### Service with Background Worker

```yaml
services:
  myservice-web:
    image: myservice:latest
    command: web
    labels:
      - "traefik.enable=true"
      # ... traefik config
    networks:
      - traefik-net
      
  myservice-worker:
    image: myservice:latest
    command: worker
    networks:
      - internal-net
```

### Service with Scheduled Tasks

```yaml
services:
  myservice:
    image: myservice:latest
    # ...
    
  myservice-cron:
    image: myservice:latest
    command: crond -f
    # or use ofelia/supercronic
```

## Troubleshooting

### Service not accessible

1. Check container is running: `docker compose ps`
2. Check Traefik can reach it: `docker compose logs traefik | grep myservice`
3. Verify DNS resolves: `dig myservice.yourdomain.com`
4. Check Cloudflare tunnel: Cloudflare Dashboard → Zero Trust → Tunnels

### Database connection failed

1. Verify persistence stack is running
2. Check service is on `persistence-net`
3. Verify credentials match persistence `.env`
4. Test connection: `docker exec myservice nc -zv postgres 5432`

### Container keeps restarting

1. Check logs: `docker compose logs myservice`
2. Verify required environment variables are set
3. Check volume permissions
4. Try running interactively: `docker compose run --rm myservice sh`
