# Ansible Playbook - Quick Reference

## Using Makefile (Easiest!)

From the project root, you can use `make` commands:

```bash
# See all available commands
make help

# Most common
make deploy              # Deploy configs
make initial             # Initial setup
make pull                # Backup from server
make check               # Dry run

# Individual components
make traefik             # Just Traefik
make docker              # Just Docker
make restart             # Just restart containers
```

---

## Common Commands (Direct Ansible)

### 🚀 Full Setup (First Time)
```bash
ansible-playbook 00_main.yml -i inventory.ini
```
Runs everything from scratch.

---

### ⚙️ Initial Setup (System Only)
```bash
ansible-playbook 00_main.yml -i inventory.ini --tags initial
```
Sets up OS, Docker, users, firewall, deploys configs.

---

### 📦 Deploy Configuration
```bash
ansible-playbook 00_main.yml -i inventory.ini --tags deploy
```
**Use this most often!** Copies config files and restarts services.

---

### 💾 Pull/Backup Configs
```bash
ansible-playbook 00_main.yml -i inventory.ini --tags pull
```
Pulls server configs back to local machine for backup.

---

## Individual Components

```bash
# Just restart containers
ansible-playbook 00_main.yml -i inventory.ini --tags restart

# Just update Traefik
ansible-playbook 00_main.yml -i inventory.ini --tags traefik

# Just Docker setup
ansible-playbook 00_main.yml -i inventory.ini --tags docker

# Just OS configuration
ansible-playbook 00_main.yml -i inventory.ini --tags os

# Just firewall
ansible-playbook 00_main.yml -i inventory.ini --tags firewall
```

---

## Typical Workflows

### Day 1: Setup New Server
```bash
# Step 1: Initial system setup
ansible-playbook 00_main.yml -i inventory.ini --tags initial

# Step 2: Verify everything works (check http://your-ip:8123)

# Step 3: Configure Cloudflare Tunnel (see terraform/)
```

### Daily: Update Configurations
```bash
# Edit local files (automations.yaml, etc.)
# Then deploy:
ansible-playbook 00_main.yml -i inventory.ini --tags deploy
```

### Weekly/Monthly: Backup Configs
```bash
# Pull server configs to local for backup
ansible-playbook 00_main.yml -i inventory.ini --tags pull
```

---

## Troubleshooting

```bash
# Verbose output
ansible-playbook 00_main.yml -i inventory.ini --tags deploy -vvv

# Test connectivity
ansible all -i inventory.ini -m ping

# Check what would run (dry run)
ansible-playbook 00_main.yml -i inventory.ini --tags deploy --check
```

## On the Server

```bash
# View container logs
docker compose logs -f --tail=50

# Check container status
docker compose ps

# Restart specific service
docker compose restart hassio

# Restart all services
docker compose down && docker compose up -d
```

## Bluetooth Setup

```bash
# Setup Bluetooth (BlueZ) for Home Assistant
# Required if you see: "DBus service not found" error
ansible-playbook setup_bluetooth.yml -i inventory.ini

# Then restart Home Assistant container
docker restart hassio
```

This installs BlueZ, enables the bluetooth service, and verifies D-Bus is accessible.

