# Home Lab Server Stack

A complete Infrastructure-as-Code (IaC) setup for running Home Assistant and supporting services on a Raspberry Pi (or any Linux server), with secure external access via Cloudflare Tunnel. I use something similar to this, and since AI can template out my configuration, I might as well help others get a homelab up and running. 

## Few disclaimers
- MIT license, use at your own risk
- Cut an issue if you have trouble and will try to help
- Feel free to contribute any cool things you are adding
- Nextcloud, grafana, is still a work in progress on my end

### Media Stack & Torrenting Notice

This repository includes an **optional** media automation stack (Sonarr, Radarr, Prowlarr, qBittorrent) that is **commented out by default**.

**Important:**
- **Use only for legal content** - Linux ISOs, public domain media, Creative Commons content, or media you own
- **You are responsible** for complying with copyright laws in your jurisdiction
- **VPN Use** - The Gluetun container routes all torrent traffic through a VPN. Never torrent without a VPN
- **Piracy** - I cannot and will not help with acquiring copyrighted content

The *arr stack is a powerful tool for **organizing media you legally own** or for downloading **legally free content**. Many people use it to manage their personal DVD/Blu-ray rips or public domain films

---

## 📑 Table of Contents

<!-- TOC generated with markdown-toc or manually maintained -->
<!-- To regenerate: npx markdown-toc -i README.md -->

- [What This Provides](#-what-this-provides)
- [Services Overview](#-services-overview)
- [Architecture](#️-architecture)
- [Prerequisites](#-prerequisites)
- [Token & Credential Setup](#-token--credential-setup)
  - [Cloudflare API Token](#1-cloudflare-api-token)
  - [Cloudflare Account & Zone IDs](#2-cloudflare-account--zone-ids)
  - [Encryption Key](#3-encryption-key)
  - [Grafana Credentials](#4-grafana-credentials)
  - [Nextcloud Credentials](#5-nextcloud-credentials)
  - [VPN Credentials (Optional)](#6-vpn-credentials-optional)
- [Quick Start](#-quick-start)
- [Project Structure](#-project-structure)
- [Make Commands](#-make-commands)
- [Security Notes](#-security-notes)
- [Documentation](#-documentation)
- [Adding More Services](#-adding-more-services)
- [Troubleshooting](#-troubleshooting)
- [Contributing](#-contributing)
- [License](#-license)
- [Acknowledgments](#-acknowledgments)

---

## 🎯 What This Provides

- **Hardened Linux Server** - Disables root access, enables backups, sets up firewall with UFW, installs docker and some other things that I like to use on in linux.
- **Home Assistant** - Open-source home automation
- **Traefik** - Modern reverse proxy with automatic SSL
- **Cloudflare Tunnel** - Secure external access without port forwarding
- **AdGuard Home** - Network-wide ad blocking and DNS
- **Prometheus + Grafana** - Monitoring stack with beautiful dashboards
- **Nextcloud** - Self-hosted cloud storage (Google Drive alternative)
- **Homarr** - Beautiful dashboard for your services
- **Portainer** - Docker container management
- **OpenVPN** - VPN access to your home network
- **AirConnect** - Chromecast to AirPlay bridge

---

## 🐳 Services Overview

| Service | Port | Purpose | External Access |
|---------|------|---------|-----------------|
| **Home Assistant** | 8123 | Smart home automation platform. Controls lights, sensors, switches, and automations. The brain of your smart home. | ✅ Via Cloudflare Tunnel |
| **Traefik** | 80, 8080 | Reverse proxy and load balancer. Routes incoming traffic to the correct service and adds security headers. Dashboard on 8080. | Internal routing only |
| **Cloudflared** | - | Cloudflare Tunnel connector. Creates a secure outbound connection to Cloudflare, enabling HTTPS access without opening ports on your router. | Outbound only |
| **AdGuard Home** | 53, 3000 | Network-wide ad blocker and DNS server. Blocks ads, trackers, and malware at the DNS level for all devices on your network. | ✅ Web UI via Tunnel |
| **Homarr** | 7575 | Beautiful dashboard for your homelab. Provides a single page to access all your services with customizable widgets. | Optional |
| **Portainer** | 9000 | Docker management UI. View containers, logs, networks, and volumes through a web interface instead of CLI. | Optional |
| **AirConnect** | - | Chromecast/DLNA to AirPlay bridge. Allows Apple devices to stream audio to Chromecast or DLNA speakers via AirPlay. | ❌ Local only |

### Monitoring Stack (Prometheus + Grafana)

| Service | Port | Purpose | External Access |
|---------|------|---------|-----------------|
| **Prometheus** | 9090 | Time-series database for metrics. Collects and stores metrics from all your services. Query with PromQL. | ✅ Via Tunnel (add auth!) |
| **Grafana** | 3001 | Metrics visualization and dashboards. Beautiful graphs and alerts for your homelab. Pre-configured with Prometheus. | ✅ Via Tunnel |
| **Node Exporter** | 9100 | System metrics collector. Exposes CPU, memory, disk, and network stats from the host machine to Prometheus. | ❌ Local only |
| **cAdvisor** | 8081 | Container metrics collector. Monitors resource usage and performance of all Docker containers. | ❌ Local only |

### Cloud Storage (Nextcloud)

| Service | Port | Purpose | External Access |
|---------|------|---------|-----------------|
| **Nextcloud** | 8082 | Self-hosted cloud storage and collaboration platform. Sync files, calendars, contacts across devices. Alternative to Google Drive/Dropbox. | ✅ Via Tunnel |
| **MariaDB** | - | Database backend for Nextcloud. Stores user data, file metadata, and app configurations. | ❌ Internal only |
| **Redis** | - | In-memory cache for Nextcloud. Improves performance by caching frequently accessed data. | ❌ Internal only |

### Optional Services (Commented in docker-compose.yaml)

| Service | Port | Purpose |
|---------|------|---------|
| **OpenVPN** | 943, 1194 | VPN server for secure remote access to your home network when you're away. |
| **Mosquitto** | 1883 | MQTT broker for IoT devices. Enables communication between smart home devices. |
| **Homebridge** | 8581 | Exposes non-HomeKit devices to Apple Home app. |

### Media Stack (⚠️ See [Legal Notice](#️-media-stack--torrenting-notice))

| Service | Port | Purpose |
|---------|------|---------|
| **Gluetun** | - | **Required VPN client**. Routes all download traffic through your VPN provider. |
| **Jellyfin** | 8096 | Media server. Stream your personal media library to any device. |
| **Sonarr** | 8989 | TV show organizer. Manages and organizes your TV series library. |
| **Radarr** | 7878 | Movie organizer. Manages and organizes your movie library. |
| **Prowlarr** | 9696 | Indexer manager for Sonarr and Radarr. |
| **qBittorrent** | 8085 | Torrent client. **All traffic routes through Gluetun VPN**. |

---

## 🏗️ Architecture

```
Internet → Cloudflare (HTTPS) → Cloudflare Tunnel → Traefik → Home Assistant
                                                       ↓
                                               Other Services
```

- **Cloudflare Tunnel**: Provides secure HTTPS access without exposing ports
- **Traefik**: Routes traffic to services, adds required headers for Home Assistant
- **Docker Compose**: Manages all services as containers

---

## 📋 Prerequisites

### Hardware
- Raspberry Pi 4 (4GB+ recommended) or any Linux server
- USB Zigbee adapter (optional, for smart home devices)
- External storage (optional, for backups)

### Software
- Raspberry Pi OS (64-bit) or Ubuntu Server
- Docker and Docker Compose
- Ansible (on your local machine)
- Terraform (for Cloudflare management)

### Accounts
- [Cloudflare account](https://cloudflare.com) with a domain configured
- Domain name pointed to Cloudflare nameservers

---

## 🔑 Token & Credential Setup

Before deploying, you'll need to create several tokens and credentials. This section walks you through each one.

### 1. Cloudflare API Token

The API token allows Terraform to manage your Cloudflare tunnel and DNS records.

**Steps to create:**

1. Go to [Cloudflare API Tokens](https://dash.cloudflare.com/profile/api-tokens)
2. Click **"Create Token"**
3. Click **"Create Custom Token"**
4. Configure permissions:

   | Permission | Access |
   |------------|--------|
   | Zone → DNS | Edit |
   | Account → Cloudflare Tunnel | Edit |
   | Account → Cloudflare Tunnel | Read |

5. Under **Zone Resources**, select: `Include → Specific zone → your-domain.com`
6. Under **Account Resources**, select: `Include → Your Account`
7. Click **"Continue to summary"** → **"Create Token"**
8. **Copy the token immediately** (you won't see it again!)

**Where to use it:**
```bash
# In terraform/terraform.tfvars
cloudflare_api_token = "your-token-here"
```

### 2. Cloudflare Account & Zone IDs

These IDs tell Terraform which Cloudflare account and domain to manage.

**Finding your Account ID:**
1. Go to [Cloudflare Dashboard](https://dash.cloudflare.com/)
2. The Account ID is in the URL: `dash.cloudflare.com/ACCOUNT_ID_HERE/...`
3. Or: Click any domain → scroll down on Overview page → right sidebar shows "Account ID"

**Finding your Zone ID:**
1. Go to [Cloudflare Dashboard](https://dash.cloudflare.com/)
2. Click on your domain
3. On the Overview page, scroll down
4. Find **"Zone ID"** in the right sidebar under "API"

**Where to use them:**
```bash
# In terraform/terraform.tfvars
cloudflare_account_id = "your-account-id-here"
cloudflare_zone_id    = "your-zone-id-here"
```

### 3. Encryption Key

Used by Homarr to encrypt sensitive data. Generate a random 32-byte hex string.

**Generate with OpenSSL:**
```bash
openssl rand -hex 32
```

**Or with Python:**
```bash
python3 -c "import secrets; print(secrets.token_hex(32))"
```

**Where to use it:**
```bash
# In .env
ENCRYPTION_KEY=your-64-character-hex-string-here
```

### 4. Grafana Credentials

Default credentials for the Grafana dashboard. **Change these in production!**

**Where to use them:**
```bash
# In .env
GRAFANA_USER=admin
GRAFANA_PASSWORD=your_secure_password_here
```

### 5. Nextcloud Credentials

Nextcloud requires database credentials and an admin account.

**Where to use them:**
```bash
# In .env
NEXTCLOUD_ADMIN_USER=admin
NEXTCLOUD_ADMIN_PASSWORD=your_secure_password_here
NEXTCLOUD_DB_PASSWORD=your_db_password_here
NEXTCLOUD_DB_ROOT_PASSWORD=your_db_root_password_here
NEXTCLOUD_TRUSTED_DOMAINS=localhost,192.168.1.100,nextcloud.yourdomain.com
```

> **Important**: Set `NEXTCLOUD_TRUSTED_DOMAINS` to include all hostnames/IPs you'll use to access Nextcloud.

### 6. VPN Credentials (Optional)

Only needed if you're using the Gluetun VPN container for the *arr stack.

**Where to use them:**
```bash
# In .env
OPENVPN_USER=your-vpn-username
OPENVPN_PASSWORD=your-vpn-password
```

### Summary: Files to Configure

| File | Credentials Needed |
|------|-------------------|
| `.env` | `ENCRYPTION_KEY`, `CLOUDFLARE_TUNNEL_TOKEN`, `GRAFANA_PASSWORD`, `NEXTCLOUD_*`, VPN creds (optional) |
| `terraform/terraform.tfvars` | `cloudflare_api_token`, `cloudflare_account_id`, `cloudflare_zone_id`, `domain` |
| `ansible/vars.yml` | `cloudflare_tunnel_token` (copied from Terraform output) |
| `ansible/inventory.ini` | Your server's IP address |

---

## 🚀 Quick Start

### 1. Clone and Configure

```bash
git clone <your-repo-url> hassio-config
cd hassio-config

# Copy sample files
cp sample.env .env
cp ansible/vars.yml.sample ansible/vars.yml
cp terraform/terraform.tfvars.example terraform/terraform.tfvars

# Edit configuration files with your values
vim .env
vim ansible/vars.yml
vim terraform/terraform.tfvars
```

### 2. Set Up Cloudflare Tunnel (Terraform)

```bash
cd terraform
terraform init
terraform plan
terraform apply

# Get the tunnel token for docker-compose
terraform output -raw tunnel_token
# Add this to your .env file as CLOUDFLARE_TUNNEL_TOKEN
cd ..
```

### 3. Deploy to Server (Ansible)

```bash
# Update ansible/inventory.ini with your server IP
nano ansible/inventory.ini

# Initial server setup
make initial

# Or step by step:
cd ansible
ansible-playbook 00_main.yml -i inventory.ini --tags initial
```

### 4. Access Your Services

**Local Access (LAN):**

| Service | URL |
|---------|-----|
| Home Assistant | `http://<server-ip>:8123` |
| Traefik Dashboard | `http://<server-ip>:8080` |
| Portainer | `http://<server-ip>:9000` |
| Homarr | `http://<server-ip>:7575` |
| AdGuard | `http://<server-ip>:3000` |
| Grafana | `http://<server-ip>:3001` |
| Prometheus | `http://<server-ip>:9090` |
| cAdvisor | `http://<server-ip>:8081` |
| Nextcloud | `http://<server-ip>:8082` |

**External Access (via Cloudflare Tunnel):**

Enable services in `terraform/terraform.tfvars` and run `make tf-apply`:

| Service | URL | Notes |
|---------|-----|-------|
| Home Assistant | `https://hassio.yourdomain.com` | ✅ Enabled by default |
| Nextcloud | `https://nextcloud.yourdomain.com` | Uncomment in tfvars |
| Grafana | `https://grafana.yourdomain.com` | Uncomment in tfvars |
| Prometheus | `https://prometheus.yourdomain.com` | ⚠️ Add basic auth! |
| AdGuard | `https://adguard.yourdomain.com` | Web UI only (DNS stays local) |

---

## 📁 Project Structure

```
├── ansible/                    # Server configuration playbooks
│   ├── 00_main.yml            # Main orchestration playbook
│   ├── inventory.ini          # Server inventory
│   └── vars.yml.sample        # Sample variables
├── terraform/                  # Cloudflare infrastructure
│   ├── main.tf                # Tunnel and DNS configuration
│   ├── variables.tf           # Input variables
│   └── terraform.tfvars.example
├── traefik/                    # Reverse proxy configuration
│   ├── traefik.yml            # Static config
│   └── dynamic/               # Dynamic routing rules
│       ├── hassio.yml         # Home Assistant routing
│       ├── nextcloud.yml      # Nextcloud routing
│       ├── grafana.yml        # Grafana routing
│       ├── prometheus.yml     # Prometheus routing
│       └── adguard.yml        # AdGuard routing
├── prometheus/                 # Prometheus monitoring
│   └── prometheus.yml         # Scrape configs
├── grafana/                    # Grafana dashboards
│   └── provisioning/          # Auto-provisioned datasources
├── nextcloud/                  # Nextcloud cloud storage
│   ├── config/                # Nextcloud configuration
│   └── custom_apps/           # Custom Nextcloud apps
├── homeassistant-config/       # Home Assistant configuration
│   └── configuration.yaml
├── docker-compose.yaml         # Service definitions
├── Makefile                    # Convenient command shortcuts
└── sample.env                  # Environment template
```

---

## 🔧 Make Commands

```bash
make help              # Show all available commands

# Ansible commands
make deploy            # Deploy configs and restart services
make initial           # Initial server setup
make pull              # Backup configs from server
make check             # Dry run (preview changes)

# Terraform commands
make tf-init           # Initialize Terraform
make tf-plan           # Preview infrastructure changes
make tf-apply          # Apply infrastructure changes
make tf-token          # Output tunnel token
make tf-update-env     # Update .env with tunnel token

# Utility commands
make status            # Check container status
make logs              # View all container logs
make ssh               # SSH to server
```

---

## 🔐 Security Notes

- **Never commit sensitive files** - `.env`, `terraform.tfvars`, `vars.yml` are gitignored
- **Use strong encryption keys** - Generate random values for `ENCRYPTION_KEY`
- **Cloudflare Tunnel** - No ports need to be opened on your router
- **Trusted proxies** - Home Assistant is configured to trust only Docker networks
- **Prometheus** - Has no authentication by default. Add basic auth before exposing externally (see `traefik/dynamic/prometheus.yml`)

---

## 📖 Documentation

- [Terraform README](terraform/README.md) - Cloudflare tunnel setup details
- [Ansible README](ansible/README.md) - Full playbook documentation
- [Quick Reference](ansible/QUICK_REFERENCE.md) - Command cheat sheet

---

## 🔌 Adding More Services

### Pre-configured Services

The following services already have Traefik routes configured in `traefik/dynamic/`:

| Service | Traefik Config | Just Enable in Terraform |
|---------|---------------|--------------------------|
| Nextcloud | `nextcloud.yml` | ✅ Ready |
| Grafana | `grafana.yml` | ✅ Ready |
| Prometheus | `prometheus.yml` | ⚠️ Add basic auth first! |
| AdGuard | `adguard.yml` | ✅ Ready (Web UI only) |

To enable external access, uncomment the service in `terraform/terraform.tfvars` and run:
```bash
make tf-apply
make deploy
```

### Adding a New Service

#### 1. Add to docker-compose.yaml

```yaml
  myservice:
    image: myservice/image:latest
    container_name: myservice
    restart: unless-stopped
    ports:
      - "8000:8000"  # Local access only
    networks:
      - internal
```

#### 2. Add Traefik Route (for external access)

Create `traefik/dynamic/myservice.yml`:

```yaml
http:
  routers:
    myservice:
      rule: "Host(`myservice.yourdomain.com`)"
      service: myservice
      entrypoints:
        - web
      priority: 10

  services:
    myservice:
      loadBalancer:
        servers:
          - url: "http://myservice:8000"
```

#### 3. Add Cloudflare DNS (Terraform)

In `terraform/terraform.tfvars`:

```hcl
additional_services = {
  myservice = {
    subdomain   = "myservice"
    service_url = "http://traefik:80"
    enabled     = true
  }
}
```

#### 4. Deploy

```bash
make tf-apply    # Update Cloudflare
make deploy      # Deploy to server
```

---

## 🐛 Troubleshooting

### Services not accessible externally

1. Check Cloudflare tunnel status in dashboard
2. Verify tunnel token in `.env` matches Terraform output
3. Check cloudflared logs: `make logs` or `docker compose logs cloudflared`

### Home Assistant login issues

1. Verify `configuration.yaml` has trusted proxies configured
2. Check Traefik is adding X-Forwarded-Proto header
3. Clear browser cookies and try again

### Container won't start

```bash
make status              # Check container status
docker compose logs -f   # View logs
docker compose config    # Validate compose file
```

---

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

---

## 📄 License

MIT License - See [LICENSE](LICENSE) for details.

---

## 🙏 Acknowledgments

- [Home Assistant](https://www.home-assistant.io/)
- [Traefik](https://traefik.io/)
- [Cloudflare](https://cloudflare.com/)
- [Ansible](https://www.ansible.com/)
- [Terraform](https://www.terraform.io/)
