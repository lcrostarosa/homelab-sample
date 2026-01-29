# Productivity Stack

Document management and cloud storage solutions:
- **Paperless-ngx** - Document management with OCR and full-text search
- **Gotenberg** - PDF generation service
- **Tika** - Document text extraction
- **Nextcloud** - Self-hosted cloud storage (Dropbox/Google Drive alternative)

## Prerequisites

- Core stack running (Traefik)
- Persistence stack running (PostgreSQL + Redis)

## Quick Start

1. Ensure persistence stack is running with required databases:
   ```bash
   cd ../persistence
   docker compose up -d
   ```

2. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

3. Edit `.env` with your values:
   - Generate `PAPERLESS_SECRET_KEY`
   - Set admin passwords
   - Set storage paths
   - Add database passwords from persistence stack

4. Create directories:
   ```bash
   mkdir -p media export consume nextcloud-data
   ```

5. Start the stack:
   ```bash
   docker compose up -d
   ```

## Services

| Service | Port | Purpose |
|---------|------|---------|
| Paperless | 8000 (localhost) | Document management |
| Gotenberg | 3000 (internal) | PDF generation |
| Tika | 9998 (internal) | Text extraction |
| Nextcloud | 8082 (localhost) | Cloud storage |

## Traefik Routes

- `https://paperless.yourdomain.com` - Paperless-ngx
- `https://nextcloud.yourdomain.com` - Nextcloud

---

## Paperless-ngx

### First-Time Setup

1. Navigate to `https://paperless.yourdomain.com`
2. Login with credentials from `.env`
3. Configure basic settings in Admin panel

### Document Consumption

Drop documents into the consume folder:
```bash
cp document.pdf ./consume/
```

Paperless will:
1. OCR the document
2. Extract text and metadata
3. Apply matching rules
4. Archive and index

### Folder Structure
```
./consume/        # Drop documents here
./media/          # Processed documents
  └── documents/
      ├── originals/
      └── archive/
./export/         # Export destination
```

### Consumption Options

**Email consumption**: Configure in Admin → Mail rules

**Scanner integration**: Point network scanner to consume folder (via Samba/NFS)

**Mobile upload**: Use Paperless mobile app or web interface

### Tagging & Organization

- **Tags**: Categorize documents (tax, medical, receipts)
- **Correspondents**: Who sent/created the document
- **Document Types**: Invoice, letter, receipt, etc.
- **Storage Paths**: Custom organization rules

### Backup
```bash
# Export all documents and metadata
docker exec paperless document_exporter /usr/src/paperless/export

# Database backup (via persistence stack)
docker exec postgres pg_dump -U paperless -Fc paperless > paperless_backup.dump
```

---

## Nextcloud

### First-Time Setup

1. Navigate to `https://nextcloud.yourdomain.com`
2. Login with credentials from `.env`
3. Complete setup wizard

### Recommended Apps

Install from Apps menu:
- **Calendar** - CalDAV calendar
- **Contacts** - CardDAV contacts
- **Talk** - Video calls
- **Notes** - Markdown notes
- **Tasks** - To-do lists
- **Deck** - Kanban boards

### Desktop & Mobile Clients

- [Desktop Client](https://nextcloud.com/install/#install-clients)
- [iOS App](https://apps.apple.com/app/nextcloud/id1125420102)
- [Android App](https://play.google.com/store/apps/details?id=com.nextcloud.client)

### Performance Tuning

After initial setup, run:
```bash
docker exec -u www-data nextcloud php occ maintenance:update:htaccess
docker exec -u www-data nextcloud php occ db:add-missing-indices
docker exec -u www-data nextcloud php occ db:convert-filecache-bigint
```

### Cron Jobs

Enable system cron (better than AJAX/webcron):
```bash
# Add to host crontab
*/5 * * * * docker exec -u www-data nextcloud php cron.php
```

Or use the cron container approach (add to docker-compose.yml).

### External Storage

Mount external drives or NAS:
1. Enable "External storage support" app
2. Admin → External storage
3. Add mount (SMB, S3, FTP, etc.)

### Backup
```bash
# Enable maintenance mode
docker exec -u www-data nextcloud php occ maintenance:mode --on

# Backup database
docker exec postgres pg_dump -U nextcloud -Fc nextcloud > nextcloud_backup.dump

# Backup data
rsync -av ./nextcloud-data/ /backup/nextcloud-data/

# Disable maintenance mode
docker exec -u www-data nextcloud php occ maintenance:mode --off
```

---

## Troubleshooting

### Paperless: Documents not processing
- Check consume folder permissions
- View logs: `docker compose logs paperless`
- Verify Tika/Gotenberg are running

### Paperless: OCR quality poor
- Check language setting (PAPERLESS_OCR_LANGUAGE)
- Ensure document is not password-protected
- Try different scan quality

### Nextcloud: Untrusted domain error
- Add domain to NEXTCLOUD_TRUSTED_DOMAINS
- Or edit config/config.php inside container

### Nextcloud: Performance issues
- Enable Redis caching (already configured)
- Run maintenance commands above
- Enable APCu if available

### Both: Database connection failed
- Verify persistence stack is running
- Check database passwords match
- Ensure services are on persistence-net
