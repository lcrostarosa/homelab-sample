# Ansible Playbook - Homelab Server Configuration

This Ansible playbook configures your homelab server with different execution modes for flexibility during setup and deployment.

## Quick Start with Makefile

From the project root, use `make` commands:

```bash
# See all available commands
make help

# Most common
make deploy        # Deploy configs and restart services
make initial       # Initial server setup  
make pull          # Backup configs from server
```

Or use the full ansible-playbook commands below for more control.

## Prerequisites

- Ansible installed on your local machine
- SSH access to the target server
- Update `inventory.ini` with your server details
- Copy `vars.yml.sample` to `vars.yml` and configure your settings

## Execution Modes

The playbook supports three main execution modes using Ansible tags:

### 1. Full Setup (Default)

Runs everything - complete server setup from scratch.

```bash
ansible-playbook 00_main.yml -i inventory.ini
# OR explicitly:
ansible-playbook 00_main.yml -i inventory.ini --tags full
```

**What it does:**
- OS configuration and package installation
- User creation and permissions
- Docker installation and configuration
- Firewall setup
- Mount configuration
- Cron jobs setup
- Traefik installation and configuration
- Deploy configuration files
- Start all services

**When to use:**
- First-time server setup
- Complete rebuild/reinstall
- Major system changes

---

### 2. Initial Setup

Runs system setup tasks: OS, users, Docker, firewall, mounts, and Traefik configuration.

```bash
ansible-playbook 00_main.yml -i inventory.ini --tags initial
```

**What it does:**
- OS updates and package installation
- User and group creation
- Docker installation
- Firewall configuration
- Mount points setup
- Traefik configuration
- Deploy initial configuration files
- Start all Docker containers

**When to use:**
- Setting up a new server for the first time
- Need to install system dependencies
- Preparing server before enabling services

---

### 3. Deploy Mode

Quick deployment - copies configuration files from your local directory and restarts containers.

```bash
ansible-playbook 00_main.yml -i inventory.ini --tags deploy
```

**What it does:**
- Copy updated configuration files
  - Home Assistant configs
  - Docker Compose files
  - Service configurations
- Restart Docker containers

**When to use:**
- Updating Home Assistant automations
- Changing Docker Compose configuration
- Deploying new service configurations
- Quick iterative development
- After making local configuration changes

---

### 4. Pull Configs (Backup/Sync)

Pull configuration files from the remote server back to your local machine.

```bash
# As part of main playbook:
ansible-playbook 00_main.yml -i inventory.ini --tags pull

# OR as standalone:
make pull
```

**What it does:**
- Pull Home Assistant configuration files (YAML files)
- Pull Docker Compose and .env files
- **Excludes**: databases, logs, secrets

**When to use:**
- Backing up server configurations to local machine
- Syncing changes made directly on the server
- Before making major local changes (backup first)
- Regular backup routine

**Note**: This is a one-way sync from remote → local. It will overwrite your local files with the server versions.

---

## Individual Component Tags

You can also run individual components:

```bash
# Just OS setup
ansible-playbook 00_main.yml -i inventory.ini --tags os

# Just Docker installation
ansible-playbook 00_main.yml -i inventory.ini --tags docker

# Just Traefik configuration
ansible-playbook 00_main.yml -i inventory.ini --tags traefik

# Just restart containers
ansible-playbook 00_main.yml -i inventory.ini --tags restart

# Just pull configs (backup)
ansible-playbook 00_main.yml -i inventory.ini --tags pull

# Just firewall configuration
ansible-playbook 00_main.yml -i inventory.ini --tags firewall

# Just cron jobs
ansible-playbook 00_main.yml -i inventory.ini --tags crons

# Just mounts
ansible-playbook 00_main.yml -i inventory.ini --tags mounts
```

## Common Workflows

### First-Time Setup

```bash
# 1. Initial system setup
ansible-playbook 00_main.yml -i inventory.ini --tags initial

# 2. Verify services are running
# Test: http://your-server-ip:8123

# 3. Access externally via Cloudflare Tunnel
# https://hassio.yourdomain.com
```

### Daily Development Workflow

```bash
# Edit your local config files (automations.yaml, configuration.yaml, etc.)
# Then deploy changes:
ansible-playbook 00_main.yml -i inventory.ini --tags deploy
```

### Backup Workflow

```bash
# Backup server configs to local machine (weekly/monthly)
ansible-playbook 00_main.yml -i inventory.ini --tags pull
```

## File Structure

```
ansible/
├── 00_main.yml                 # Main playbook with all tasks
├── 01_os.yml                   # OS setup and packages
├── 02_cronjobs.yml             # Cron job configuration
├── 03_traefik.yml              # Traefik setup
├── 04_backup.yml               # Backup tasks
├── 05_mounts.yml               # Mount points
├── 06_docker.yml               # Docker installation
├── 07_firewall.yml             # Firewall rules
├── 08_hassio.yml               # Config file deployment
├── 09_enable_ssl.yml           # SSL configuration (optional)
├── 10_restart_containers.yml   # Container restart tasks
├── 11_pull_configs.yml         # Pull configs from remote
├── inventory.ini               # Server inventory
├── vars.yml.sample             # Sample configuration
├── startup-docker-cluster.service # Systemd service
└── README.md                   # This file
```

## Configuration

### inventory.ini

```ini
[homelab]
192.168.1.100 ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/id_ed25519
```

### vars.yml

Copy from `vars.yml.sample` and configure:
- Cloudflare tunnel token
- Domain names
- External drives (optional)

## Troubleshooting

### Playbook fails during deployment

```bash
# Check SSH connectivity
ansible all -i inventory.ini -m ping

# Run with verbose output
ansible-playbook 00_main.yml -i inventory.ini --tags deploy -vvv
```

### Containers won't start

```bash
# SSH to server and check logs
ssh ubuntu@your-server
cd /home/ubuntu/hassio-config
docker compose logs -f
```

## Best Practices

1. **Always test locally first** - Make changes to your local config files and test before deploying

2. **Use deploy mode for quick iterations** - The deploy tag is fast and safe for configuration changes

3. **Keep vars.yml secure** - Never commit `vars.yml` to version control (it contains sensitive data)

4. **Backup before major changes** - Use the pull tag to backup configs before big changes

5. **Run initial setup once** - After initial server setup, you should primarily use `--tags deploy`

