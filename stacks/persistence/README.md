# Persistence Stack

Shared database infrastructure for all homelab services:
- **PostgreSQL 16** with pgvector extension for ML/AI vector search
- **Redis 7** with AOF persistence for caching and sessions

## Why Shared Databases?

Running one PostgreSQL instance for multiple services:
- ✅ Less resource usage (RAM, CPU)
- ✅ Easier backups (one database to backup)
- ✅ Simpler maintenance
- ⚠️ Single point of failure (mitigate with backups!)

## Prerequisites

- Docker and Docker Compose installed
- At least 1GB RAM available for databases

## Quick Start

1. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

2. Edit `.env` and set strong passwords for:
   - `POSTGRES_PASSWORD` - Root PostgreSQL password
   - `REDIS_PASSWORD` - Redis password
   - Individual service passwords (optional, creates databases on startup)

3. Start the stack:
   ```bash
   docker compose up -d
   ```

4. Verify health:
   ```bash
   docker compose ps
   docker compose logs postgres
   ```

## Services

| Service | Port | Purpose |
|---------|------|---------|
| PostgreSQL | 5432 (internal) | Primary database |
| Redis | 6379 (internal) | Cache & sessions |

## Network

This stack creates the `persistence-net` network. Other stacks connect to databases by:

1. Adding to their docker-compose.yml:
   ```yaml
   networks:
     persistence-net:
       external: true
   ```

2. Using these connection strings:
   - PostgreSQL: `postgresql://user:password@postgres:5432/dbname`
   - Redis: `redis://:password@redis:6379`

## Databases Created

The init script creates databases based on environment variables:

| Database | User | For Service | Extensions |
|----------|------|-------------|------------|
| paperless | paperless | Paperless-ngx | - |
| immich | immich | Immich | vector, earthdistance, cube |
| nextcloud | nextcloud | Nextcloud | - |
| vaultwarden | vaultwarden | Vaultwarden | - |
| grafana | grafana | Grafana | - |

## Configuration

### PostgreSQL

- Data stored in `postgres_data` Docker volume
- pgvector extension pre-installed for ML features
- Init scripts run on first start only

### Redis

- AOF persistence enabled (data survives restarts)
- Max memory configurable via `REDIS_MAXMEMORY`
- LRU eviction policy when memory limit reached

## Connecting Services

### From Another Stack

```yaml
# In your service's docker-compose.yml
services:
  myservice:
    environment:
      - DATABASE_URL=postgresql://myservice:${MYSERVICE_DB_PASSWORD}@postgres:5432/myservice
      - REDIS_URL=redis://:${REDIS_PASSWORD}@redis:6379
    networks:
      - persistence-net

networks:
  persistence-net:
    external: true
```

### Manual Database Operations

```bash
# Connect to PostgreSQL
docker exec -it postgres psql -U postgres

# Connect to specific database
docker exec -it postgres psql -U paperless -d paperless

# Redis CLI
docker exec -it redis redis-cli -a your-password
```

## Backup & Restore

### PostgreSQL Backup

```bash
# Backup all databases
docker exec postgres pg_dumpall -U postgres > backup.sql

# Backup specific database
docker exec postgres pg_dump -U postgres immich > immich_backup.sql

# Compressed backup
docker exec postgres pg_dump -U postgres -Fc immich > immich_backup.dump
```

### PostgreSQL Restore

```bash
# Restore all databases
cat backup.sql | docker exec -i postgres psql -U postgres

# Restore specific database
cat immich_backup.sql | docker exec -i postgres psql -U postgres -d immich

# Restore from compressed backup
docker exec -i postgres pg_restore -U postgres -d immich < immich_backup.dump
```

### Redis Backup

Redis AOF files are in the `redis_data` volume:
```bash
# Copy AOF file
docker cp redis:/data/appendonlydir ./redis-backup/
```

## Troubleshooting

### PostgreSQL won't start
- Check logs: `docker compose logs postgres`
- Verify password doesn't contain special characters that need escaping
- Ensure data volume has correct permissions

### Redis memory issues
- Increase `REDIS_MAXMEMORY` in .env
- Check current memory: `docker exec redis redis-cli -a password INFO memory`

### Connection refused
- Ensure both services show as healthy: `docker compose ps`
- Verify service is on `persistence-net`: `docker network inspect persistence-net`
