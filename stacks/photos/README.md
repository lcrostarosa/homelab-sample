# Photos Stack - Immich

Self-hosted Google Photos alternative with AI-powered features:
- **Automatic Backup** - iOS/Android apps for automatic photo backup
- **AI Search** - Search photos by content, faces, locations
- **Face Recognition** - Automatic grouping by person
- **Smart Albums** - Auto-generated memories and albums
- **RAW Support** - Professional camera format support
- **Video Support** - Full video backup and playback

## Prerequisites

- Core stack running (Traefik)
- Persistence stack running (PostgreSQL + Redis)
- Storage space for photos (recommend separate drive/NAS)

## Quick Start

1. Ensure persistence stack is running with Immich database:
   ```bash
   cd ../persistence
   docker compose up -d
   ```

2. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

3. Edit `.env`:
   - Set `UPLOAD_LOCATION` to your photo storage path
   - Set database and Redis passwords from persistence stack

4. Start with CPU (default):
   ```bash
   docker compose up -d
   ```

   Or with NVIDIA GPU:
   ```bash
   docker compose --profile gpu-nvidia up -d
   ```

   Or with Intel GPU:
   ```bash
   docker compose --profile gpu-intel up -d
   ```

5. Access at `https://photos.yourdomain.com`

## Services

| Service | Port | Purpose |
|---------|------|---------|
| Immich Server | 2283 (localhost) | Main application |
| Machine Learning | 3003 (internal) | AI processing |

## First-Time Setup

1. Navigate to `https://photos.yourdomain.com`
2. Create admin account
3. Download mobile apps:
   - [iOS App Store](https://apps.apple.com/app/immich/id1613945652)
   - [Google Play Store](https://play.google.com/store/apps/details?id=app.alextran.immich)
4. Configure backup settings in app

## GPU Profiles

| Profile | Image Tag | Best For |
|---------|-----------|----------|
| `cpu` (default) | `latest` | Small libraries, RPi, simplicity |
| `gpu-nvidia` | `latest-cuda` | Large libraries, fast ML |
| `gpu-intel` | `latest-openvino` | Intel CPUs with QuickSync |

### Switching Profiles

```bash
# Stop current
docker compose down

# Start with different profile
docker compose --profile gpu-nvidia up -d
```

See `docs/GPU-SETUP.md` for detailed GPU configuration.

## Storage Recommendations

### Upload Location Structure
```
/path/to/photos/
├── library/          # Processed photos
├── upload/           # Incoming uploads
├── profile/          # User avatars
├── thumbs/           # Thumbnails
└── encoded-video/    # Transcoded videos
```

### Storage Sizing
| Library Size | Recommended Space |
|--------------|-------------------|
| 10,000 photos | 100GB |
| 50,000 photos | 500GB |
| 100,000+ photos | 1TB+ |

Thumbnails and transcoded videos add ~20-30% overhead.

## External Libraries

Import existing photo folders without copying:

1. Mount additional paths in docker-compose.yml:
   ```yaml
   volumes:
     - ${UPLOAD_LOCATION}:/usr/src/app/upload
     - /nas/photos:/usr/src/app/external/nas:ro
   ```

2. Add external library in Immich Admin → Libraries

## Mobile App Configuration

### Backup Settings
- Background backup: Enable
- Require WiFi: Recommended
- Require charging: Optional

### Album Sync
- Select specific albums to backup
- Exclude screenshots/downloads

## Maintenance

### Re-run Machine Learning
If ML models update or you want to re-process:
```bash
# Via Immich UI
Admin → Jobs → Run Machine Learning jobs
```

### Database Maintenance
```bash
# Vacuum and analyze
docker exec postgres psql -U immich -d immich -c "VACUUM ANALYZE;"
```

### Clear ML Cache
```bash
docker volume rm immich_model_cache
docker compose up -d
```

## Backup Strategy

### What to Backup
1. **Upload folder** - Your actual photos (most important!)
2. **PostgreSQL database** - Metadata, albums, faces
3. **Model cache** - Optional (can be regenerated)

### Backup Commands
```bash
# Photos (use rsync for efficiency)
rsync -av /path/to/photos/ /backup/immich-photos/

# Database
docker exec postgres pg_dump -U immich -Fc immich > immich_db_backup.dump
```

## Troubleshooting

### Photos not appearing
- Check upload folder permissions
- Verify database connection in logs
- Run library scan: Admin → Jobs

### Slow ML processing
- Consider GPU profile
- Check available RAM (ML needs ~4GB)
- View progress: Admin → Jobs

### Mobile app can't connect
- Verify Cloudflare tunnel is running
- Check HTTPS certificate is valid
- Ensure server URL in app is correct

### Face recognition not working
- Enable in Admin → Machine Learning
- Minimum photos needed for face clustering
- Check ML container logs
