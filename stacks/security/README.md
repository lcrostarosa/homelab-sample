# Security Stack - Vaultwarden

Self-hosted password manager compatible with Bitwarden clients:
- **Vaultwarden** - Lightweight Bitwarden server implementation
- Full compatibility with official Bitwarden apps and extensions
- End-to-end encryption (server never sees your passwords)
- Organizations and sharing support
- Two-factor authentication

## Prerequisites

- Core stack running (Traefik)
- Persistence stack running (if using PostgreSQL)

## Quick Start

1. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

2. Edit `.env`:
   - Set your `DOMAIN`
   - Generate `VAULTWARDEN_ADMIN_TOKEN` (or leave empty to disable)
   - Set `VAULTWARDEN_DB_PASSWORD` (from persistence stack)
   - Configure SMTP for email features (optional but recommended)

3. Start the stack:
   ```bash
   docker compose up -d
   ```

4. Access at `https://vault.yourdomain.com`

## Services

| Service | Port | Purpose |
|---------|------|---------|
| Vaultwarden | 8081 (localhost) | Password manager |

## Traefik Routes

- `https://vault.yourdomain.com` - Web vault and API
- `https://vault.yourdomain.com/notifications/hub` - WebSocket for live sync

## First-Time Setup

### Option 1: Create Account (if signups enabled)

1. Navigate to `https://vault.yourdomain.com`
2. Click "Create Account"
3. Set master password (CANNOT BE RECOVERED - use strong password!)

### Option 2: Admin Panel Invite

1. Navigate to `https://vault.yourdomain.com/admin`
2. Login with admin token from `.env`
3. Invite users via email

## Client Configuration

All official Bitwarden clients work with Vaultwarden:

### Browser Extensions
- [Chrome/Edge](https://chrome.google.com/webstore/detail/bitwarden-free-password-m/nngceckbapebfimnlniiiahkandclblb)
- [Firefox](https://addons.mozilla.org/firefox/addon/bitwarden-password-manager/)
- [Safari](https://apps.apple.com/app/bitwarden/id1352778147)

### Desktop Apps
- [Download from Bitwarden](https://bitwarden.com/download/)

### Mobile Apps
- [iOS](https://apps.apple.com/app/bitwarden-password-manager/id1137397744)
- [Android](https://play.google.com/store/apps/details?id=com.x8bit.bitwarden)

### Configure Self-Hosted Server

In any client, before logging in:
1. Click gear/settings icon
2. Enter server URL: `https://vault.yourdomain.com`
3. Save and login

## Database Options

### SQLite (Simple)
Default. Good for personal use.

Change docker-compose.yml:
```yaml
environment:
  - DATABASE_URL=/data/db.sqlite3
```

### PostgreSQL (Shared)
Better for multiple users or if running persistence stack.

Keep default setting (uses persistence stack):
```yaml
environment:
  - DATABASE_URL=postgresql://vaultwarden:${VAULTWARDEN_DB_PASSWORD}@postgres:5432/vaultwarden
```

## Security Best Practices

### 1. Disable Public Signups
```bash
VAULTWARDEN_SIGNUPS_ALLOWED=false
```
Invite users via admin panel instead.

### 2. Enable Email Verification
```bash
VAULTWARDEN_SIGNUPS_VERIFY=true
```
Requires SMTP configuration.

### 3. Secure Admin Panel
Either:
- Set strong `VAULTWARDEN_ADMIN_TOKEN`
- Or disable by leaving token empty

### 4. Use Strong Master Password
- 16+ characters
- Mix of letters, numbers, symbols
- NEVER reuse elsewhere
- Consider a passphrase

### 5. Enable 2FA
In web vault: Settings → Two-step Login

Options:
- Authenticator app (recommended)
- YubiKey
- Email (requires SMTP)

### 6. Regular Backups
See backup section below.

## Organizations & Sharing

### Create Organization
1. Web vault → Organizations → New Organization
2. Add members (requires invitation)
3. Create collections for grouping

### Share Items
- Add items to organization collections
- Set permissions (read-only, can edit)
- Members with access see shared items

## Admin Panel

Access at `https://vault.yourdomain.com/admin`

Features:
- Invite new users
- View all users
- Delete users
- View organization info
- Server diagnostics

## Backup & Recovery

### What to Backup
1. **Database** - All encrypted vault data
2. **Attachments** - Files attached to items
3. **RSA keys** - Used for organization encryption

### SQLite Backup
```bash
# Stop container (ensures consistency)
docker compose stop vaultwarden

# Copy database
docker cp vaultwarden:/data/db.sqlite3 ./backup/

# Restart
docker compose start vaultwarden
```

### PostgreSQL Backup
```bash
docker exec postgres pg_dump -U vaultwarden -Fc vaultwarden > vaultwarden_backup.dump
```

### Full Data Backup
```bash
# Backup entire data volume
docker run --rm \
  -v vaultwarden_data:/data \
  -v $(pwd)/backup:/backup \
  alpine tar czf /backup/vaultwarden-data.tar.gz /data
```

### Export Your Vault
Individual users can export their vault:
1. Web vault → Tools → Export Vault
2. Choose format (JSON recommended)
3. Store securely (it's unencrypted!)

## Troubleshooting

### Can't connect from clients
- Verify HTTPS certificate is valid
- Check server URL includes `https://`
- Ensure WebSocket route is configured

### WebSocket errors
- Verify Traefik WebSocket configuration
- Check client can reach `/notifications/hub`

### Email not sending
- Verify SMTP settings
- Check for firewall blocking port 587
- View logs: `docker compose logs vaultwarden`

### Forgot master password
**Cannot be recovered!** Options:
- Delete account, create new (loses all data)
- Restore from backup if you have one

### Database locked (SQLite)
- Stop container, wait, restart
- Ensure only one instance running
