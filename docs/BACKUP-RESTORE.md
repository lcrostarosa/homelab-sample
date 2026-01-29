# Backup & Restore Guide

Comprehensive guide for backing up and restoring your homelab.

## Backup Strategy Overview

### What to Backup

| Category | Contents | Frequency | Method |
|----------|----------|-----------|--------|
| Databases | PostgreSQL data | Daily | pg_dump |
| Documents | Paperless, Nextcloud files | Daily | rsync |
| Photos | Immich uploads | Daily | rsync |
| Configs | docker-compose, .env, configs | On change | git |
| Volumes | Named Docker volumes | Weekly | tar |
| Secrets | Passwords, tokens, keys | On change | encrypted backup |

### What NOT to Backup

- Docker images (re-pull from registries)
- Log files (regenerate)
- Cache data (regenerate)
- Temporary files

## Backup Procedures

### 1. Database Backups

#### PostgreSQL - All Databases

```bash
#!/bin/bash
# backup-databases.sh

BACKUP_DIR="/srv/backups/databases"
DATE=$(date +%Y-%m-%d_%H%M)
mkdir -p "$BACKUP_DIR"

# Dump all databases
docker exec postgres pg_dumpall -U postgres | gzip > "$BACKUP_DIR/all_databases_$DATE.sql.gz"

# Or dump individually
for db in paperless immich nextcloud vaultwarden grafana; do
    docker exec postgres pg_dump -U postgres -Fc "$db" > "$BACKUP_DIR/${db}_$DATE.dump"
done

# Cleanup old backups (keep 7 days)
find "$BACKUP_DIR" -name "*.sql.gz" -mtime +7 -delete
find "$BACKUP_DIR" -name "*.dump" -mtime +7 -delete

echo "Database backup completed: $DATE"
```

#### Redis

```bash
# Trigger Redis save
docker exec redis redis-cli -a "$REDIS_PASSWORD" BGSAVE

# Copy AOF files
docker cp redis:/data/appendonlydir /srv/backups/redis/
```

### 2. File Backups

#### Immich Photos

```bash
#!/bin/bash
# backup-photos.sh

SOURCE="/srv/data/photos"
DEST="/mnt/backup/photos"

rsync -avz --delete \
    --exclude='*.tmp' \
    --exclude='thumbs/' \
    "$SOURCE/" "$DEST/"
```

#### Paperless Documents

```bash
#!/bin/bash
# backup-paperless.sh

# Export via Paperless CLI (includes metadata)
docker exec paperless document_exporter /usr/src/paperless/export

# Sync export directory
rsync -avz /srv/data/paperless/export/ /mnt/backup/paperless/
```

#### Nextcloud Files

```bash
#!/bin/bash
# backup-nextcloud.sh

# Enable maintenance mode
docker exec -u www-data nextcloud php occ maintenance:mode --on

# Backup data directory
rsync -avz --delete \
    /srv/data/nextcloud/ \
    /mnt/backup/nextcloud/

# Disable maintenance mode
docker exec -u www-data nextcloud php occ maintenance:mode --off
```

### 3. Configuration Backups

#### Docker Compose & Environment

```bash
#!/bin/bash
# backup-configs.sh

BACKUP_DIR="/srv/backups/configs"
DATE=$(date +%Y-%m-%d)
mkdir -p "$BACKUP_DIR"

# Backup all stack configs (excluding .env files - handle separately)
tar czf "$BACKUP_DIR/stacks_$DATE.tar.gz" \
    --exclude='*.env' \
    --exclude='data/' \
    /srv/docker/homelab/stacks/

# Backup Traefik configs
tar czf "$BACKUP_DIR/traefik_$DATE.tar.gz" \
    /srv/docker/homelab/stacks/core/traefik/
```

#### Secrets Backup (Encrypted)

```bash
#!/bin/bash
# backup-secrets.sh

BACKUP_DIR="/srv/backups/secrets"
DATE=$(date +%Y-%m-%d)
ENCRYPT_KEY="/root/.backup-key"  # GPG key or age key

# Collect all .env files
tar cf - $(find /srv/docker/homelab -name ".env") | \
    age -r "$(cat $ENCRYPT_KEY)" > "$BACKUP_DIR/secrets_$DATE.tar.age"

# Also backup terraform.tfvars
tar cf - /srv/docker/homelab/terraform/*/terraform.tfvars 2>/dev/null | \
    age -r "$(cat $ENCRYPT_KEY)" >> "$BACKUP_DIR/secrets_$DATE.tar.age"
```

### 4. Docker Volume Backups

```bash
#!/bin/bash
# backup-volumes.sh

BACKUP_DIR="/srv/backups/volumes"
DATE=$(date +%Y-%m-%d)
mkdir -p "$BACKUP_DIR"

# List of volumes to backup
VOLUMES=(
    "grafana_data"
    "prometheus_data"
    "vaultwarden_data"
    "uptime_kuma_data"
)

for vol in "${VOLUMES[@]}"; do
    echo "Backing up volume: $vol"
    docker run --rm \
        -v "$vol:/source:ro" \
        -v "$BACKUP_DIR:/backup" \
        alpine tar czf "/backup/${vol}_$DATE.tar.gz" -C /source .
done
```

## Automated Backup Script

### Complete Backup Script

```bash
#!/bin/bash
# /srv/scripts/backup-all.sh

set -e

BACKUP_ROOT="/srv/backups"
DATE=$(date +%Y-%m-%d_%H%M)
LOG_FILE="$BACKUP_ROOT/logs/backup_$DATE.log"

mkdir -p "$BACKUP_ROOT/logs"

exec > >(tee -a "$LOG_FILE") 2>&1

echo "=== Starting backup: $DATE ==="

# 1. Databases
echo "--- Backing up databases ---"
./backup-databases.sh

# 2. Application data
echo "--- Backing up application data ---"
./backup-photos.sh
./backup-paperless.sh
./backup-nextcloud.sh

# 3. Configurations
echo "--- Backing up configurations ---"
./backup-configs.sh

# 4. Volumes
echo "--- Backing up volumes ---"
./backup-volumes.sh

# 5. Sync to remote (optional)
echo "--- Syncing to remote storage ---"
rclone sync "$BACKUP_ROOT" remote:homelab-backups --exclude="logs/**"

echo "=== Backup completed: $(date) ==="
```

### Cron Schedule

```bash
# /etc/cron.d/homelab-backup

# Daily database backup at 2 AM
0 2 * * * root /srv/scripts/backup-databases.sh

# Daily file sync at 3 AM
0 3 * * * root /srv/scripts/backup-files.sh

# Weekly full backup on Sunday at 4 AM
0 4 * * 0 root /srv/scripts/backup-all.sh

# Monthly offsite sync on 1st at 5 AM
0 5 1 * * root rclone sync /srv/backups remote:homelab-backups
```

## Restore Procedures

### 1. Database Restore

#### Full PostgreSQL Restore

```bash
# Stop all services using the database
docker compose -f stacks/photos/docker-compose.yml down
docker compose -f stacks/productivity/docker-compose.yml down

# Restore all databases
gunzip -c /srv/backups/databases/all_databases_2024-01-15.sql.gz | \
    docker exec -i postgres psql -U postgres

# Restart services
docker compose -f stacks/photos/docker-compose.yml up -d
docker compose -f stacks/productivity/docker-compose.yml up -d
```

#### Single Database Restore

```bash
# Drop and recreate database
docker exec postgres psql -U postgres -c "DROP DATABASE IF EXISTS immich;"
docker exec postgres psql -U postgres -c "CREATE DATABASE immich OWNER immich;"

# Restore from dump
docker exec -i postgres pg_restore -U postgres -d immich < /srv/backups/databases/immich_2024-01-15.dump
```

### 2. File Restore

#### Restore Specific Files

```bash
# Restore single file/folder from rsync backup
rsync -avz /mnt/backup/photos/specific-folder/ /srv/data/photos/specific-folder/
```

#### Full Restore

```bash
# Stop service
docker compose -f stacks/photos/docker-compose.yml down

# Restore all data
rsync -avz --delete /mnt/backup/photos/ /srv/data/photos/

# Restart service
docker compose -f stacks/photos/docker-compose.yml up -d
```

### 3. Volume Restore

```bash
# Stop service using the volume
docker compose down

# Remove existing volume
docker volume rm grafana_data

# Restore from backup
docker run --rm \
    -v grafana_data:/target \
    -v /srv/backups/volumes:/backup:ro \
    alpine tar xzf /backup/grafana_data_2024-01-15.tar.gz -C /target

# Restart service
docker compose up -d
```

### 4. Complete System Restore

For disaster recovery (new server):

```bash
# 1. Install Docker and Docker Compose

# 2. Clone homelab repository
git clone https://github.com/yourusername/homelab.git /srv/docker/homelab

# 3. Restore secrets
age -d /mnt/backup/secrets/secrets_2024-01-15.tar.age | tar xf -

# 4. Create Docker networks
docker network create traefik-net
docker network create persistence-net
docker network create monitoring-net

# 5. Start persistence stack
cd /srv/docker/homelab/stacks/persistence
docker compose up -d
sleep 30  # Wait for PostgreSQL to start

# 6. Restore databases
gunzip -c /mnt/backup/databases/all_databases_2024-01-15.sql.gz | \
    docker exec -i postgres psql -U postgres

# 7. Restore file data
rsync -avz /mnt/backup/photos/ /srv/data/photos/
rsync -avz /mnt/backup/paperless/ /srv/data/paperless/
rsync -avz /mnt/backup/nextcloud/ /srv/data/nextcloud/

# 8. Start remaining stacks
cd /srv/docker/homelab/stacks/core && docker compose up -d
cd /srv/docker/homelab/stacks/monitoring && docker compose up -d
cd /srv/docker/homelab/stacks/photos && docker compose up -d
cd /srv/docker/homelab/stacks/productivity && docker compose up -d
cd /srv/docker/homelab/stacks/security && docker compose up -d

# 9. Verify services
docker ps
curl -I https://your-domain.com
```

## Backup Verification

### Test Restore Monthly

```bash
#!/bin/bash
# test-restore.sh

# Restore to temporary location
TEMP_DIR=$(mktemp -d)

# Test database restore
docker exec postgres pg_restore -U postgres -d test_restore /srv/backups/databases/immich_latest.dump

# Verify tables exist
docker exec postgres psql -U postgres -d test_restore -c "\dt"

# Cleanup
docker exec postgres psql -U postgres -c "DROP DATABASE test_restore;"
rm -rf "$TEMP_DIR"

echo "Restore test completed successfully"
```

### Backup Health Check

```bash
#!/bin/bash
# check-backups.sh

BACKUP_DIR="/srv/backups"
MAX_AGE_HOURS=26  # Alert if backup older than 26 hours

# Check database backups
LATEST_DB=$(find "$BACKUP_DIR/databases" -name "*.sql.gz" -mmin -$((MAX_AGE_HOURS * 60)) | head -1)
if [ -z "$LATEST_DB" ]; then
    echo "WARNING: No recent database backup found!"
    exit 1
fi

# Check file backups
LATEST_FILES=$(find "$BACKUP_DIR" -name "*.tar.gz" -mmin -$((MAX_AGE_HOURS * 60)) | head -1)
if [ -z "$LATEST_FILES" ]; then
    echo "WARNING: No recent file backup found!"
    exit 1
fi

echo "Backup health check passed"
```

## Offsite Backup

### Using rclone

```bash
# Configure rclone (one-time)
rclone config

# Sync to cloud storage
rclone sync /srv/backups remote:homelab-backups \
    --exclude="logs/**" \
    --transfers=4 \
    --checkers=8
```

### Supported Destinations

- **Backblaze B2** - Cheap, reliable
- **Wasabi** - S3-compatible, no egress fees
- **Google Drive** - Free tier available
- **Hetzner Storage Box** - European, affordable

## Best Practices

1. **3-2-1 Rule**: 3 copies, 2 media types, 1 offsite
2. **Encrypt sensitive data** before offsite transfer
3. **Test restores regularly** (monthly)
4. **Monitor backup jobs** (alerts on failure)
5. **Rotate old backups** (keep 7 daily, 4 weekly, 12 monthly)
6. **Document restoration** procedures
7. **Store backup scripts** in version control
