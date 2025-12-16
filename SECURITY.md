# Security Documentation

This document describes the security architecture, threat model, and hardening measures implemented in this homelab infrastructure.

## Table of Contents

- [Threat Model](#threat-model)
- [Network Architecture](#network-architecture)
- [Service Exposure Matrix](#service-exposure-matrix)
- [Security Controls](#security-controls)
- [Container Hardening](#container-hardening)
- [Secrets Management](#secrets-management)
- [Access Patterns](#access-patterns)
- [Intentional Trade-offs](#intentional-trade-offs)
- [Incident Response](#incident-response)
- [Security Checklist](#security-checklist)

---

## Threat Model

### Assets to Protect

| Asset | Sensitivity | Impact if Compromised |
|-------|-------------|----------------------|
| Home Assistant | High | Physical security (locks, cameras), personal data |
| Cloudflare Tunnel Token | Critical | Full access to internal network |
| Database Credentials | High | Data exfiltration, service disruption |
| Grafana/Prometheus Data | Medium | Infrastructure reconnaissance |
| Nextcloud Data | High | Personal files, documents |
| Docker Socket | Critical | Full host compromise |

### Threat Actors

1. **Opportunistic Attackers** - Automated scanners looking for exposed services
2. **Targeted Attackers** - Someone specifically targeting your home network
3. **Malicious Insiders** - Someone with physical access to your network
4. **Supply Chain** - Compromised container images or dependencies

### Attack Vectors

| Vector | Mitigation |
|--------|------------|
| Exposed admin interfaces | Bound to localhost, SSH tunnel required |
| Default credentials | Forced password changes, no defaults |
| Docker socket access | docker-socket-proxy with read-only access |
| Container escape | Dropped capabilities, no-new-privileges |
| Network lateral movement | Network segmentation (edge/app/internal) |
| Brute force attacks | Rate limiting on all endpoints |
| Man-in-the-middle | HTTPS via Cloudflare, HSTS headers |

---

## Network Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              INTERNET                                        │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                         CLOUDFLARE (TLS Termination)                         │
│                         • DDoS Protection                                    │
│                         • WAF (optional)                                     │
│                         • Zero Trust Access (recommended)                    │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │ Cloudflare Tunnel
                                   │ (outbound only - no open ports)
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                              EDGE NETWORK                                    │
│  ┌─────────────┐    ┌─────────────┐                                        │
│  │ cloudflared │───▶│   traefik   │                                        │
│  │ (tunnel)    │    │ (proxy)     │                                        │
│  └─────────────┘    └──────┬──────┘                                        │
└────────────────────────────┼────────────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                              APP NETWORK                                     │
│  ┌──────────┐  ┌─────────┐  ┌───────────┐  ┌──────────┐                   │
│  │ grafana  │  │ homarr  │  │ nextcloud │  │ portainer│                   │
│  └────┬─────┘  └────┬────┘  └─────┬─────┘  └────┬─────┘                   │
└───────┼─────────────┼─────────────┼─────────────┼───────────────────────────┘
        │             │             │             │
        ▼             ▼             ▼             ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                           INTERNAL NETWORK                                   │
│  ┌────────────┐  ┌──────────────┐  ┌─────────────────┐  ┌───────────────┐ │
│  │ prometheus │  │ node-exporter│  │ nextcloud-db    │  │ docker-socket │ │
│  │            │  │              │  │ nextcloud-redis │  │    -proxy     │ │
│  └────────────┘  └──────────────┘  └─────────────────┘  └───────────────┘ │
│                                                                             │
│  ⚠️  This network is INTERNAL ONLY - no external access                    │
└─────────────────────────────────────────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                           HOST NETWORK                                       │
│  ┌───────────────────┐  ┌─────────┐  ┌────────────┐                        │
│  │  Home Assistant   │  │ AdGuard │  │ AirConnect │                        │
│  │  (IoT, mDNS)      │  │  (DNS)  │  │  (mDNS)    │                        │
│  └───────────────────┘  └─────────┘  └────────────┘                        │
│                                                                             │
│  ⚠️  Host network required for device discovery and DNS                    │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Service Exposure Matrix

### Externally Accessible (via Cloudflare Tunnel)

| Service | Subdomain | Authentication | Additional Protection |
|---------|-----------|----------------|----------------------|
| Home Assistant | `hassio.domain.com` | Built-in (+ 2FA recommended) | Cloudflare Access (recommended) |
| Nextcloud | `nextcloud.domain.com` | Built-in (+ 2FA recommended) | Cloudflare Access (recommended) |
| Grafana | `grafana.domain.com` | Built-in | Cloudflare Access (recommended) |
| AdGuard | `adguard.domain.com` | Built-in | Cloudflare Access (recommended) |

### Internal Only (Never Expose)

| Service | Port | Reason | Access Method |
|---------|------|--------|---------------|
| **Prometheus** | 9090 | No authentication | SSH tunnel only |
| **Portainer** | 9000 | Docker control | SSH tunnel only |
| **Homarr** | 7575 | Dashboard | SSH tunnel only |
| **Traefik Dashboard** | 8080 | Infrastructure info | SSH tunnel only |
| **Node Exporter** | 9100 | System metrics | Internal network only |
| **cAdvisor** | 8080 | Container metrics | Internal network only |
| **MariaDB** | 3306 | Database | Internal network only |
| **Redis** | 6379 | Cache | Internal network only |
| **Docker Socket Proxy** | 2375 | Docker API | Internal network only |

### Accessing Internal Services Securely

Use SSH port forwarding to access internal services:

```bash
# Access Prometheus
ssh -L 9090:localhost:9090 user@server
# Then open: http://localhost:9090

# Access Portainer
ssh -L 9000:localhost:9000 user@server
# Then open: http://localhost:9000

# Access Traefik Dashboard
ssh -L 8080:localhost:8080 user@server
# Then open: http://localhost:8080/dashboard/

# Access Grafana (if not exposed externally)
ssh -L 3001:localhost:3001 user@server
# Then open: http://localhost:3001

# Multiple services at once
ssh -L 9090:localhost:9090 -L 9000:localhost:9000 -L 8080:localhost:8080 user@server
```

---

## Security Controls

### 1. Network Segmentation

| Network | Purpose | External Access |
|---------|---------|-----------------|
| `edge` | Internet-facing services | Yes (via Cloudflare) |
| `app` | Application services | Via Traefik only |
| `internal` | Databases, metrics | Never |

### 2. Traefik Security Middlewares

```yaml
# Applied to all external services:
- secure-headers     # HSTS, XSS protection, CSP
- rate-limit         # 100 req/s average, burst 200
- external-secure    # Chain of above

# Applied to admin services:
- private-only       # IP allowlist (private ranges only)
- rate-limit-auth    # Stricter rate limiting (10/min)
- admin-secure       # Chain of above
```

### 3. Docker Socket Protection

**Before (Insecure):**
```yaml
volumes:
  - /var/run/docker.sock:/var/run/docker.sock  # ❌ Full access
```

**After (Hardened):**
```yaml
environment:
  - DOCKER_HOST=tcp://docker-socket-proxy:2375  # ✅ Read-only proxy
```

The `docker-socket-proxy` only allows:
- ✅ Read container list
- ✅ Read images, volumes, networks
- ❌ Create/start/stop containers
- ❌ Execute commands in containers
- ❌ Build images

---

## Container Hardening

### Security Options Applied

| Option | Purpose | Applied To |
|--------|---------|------------|
| `read_only: true` | Immutable filesystem | Most containers |
| `cap_drop: [ALL]` | Remove all capabilities | All containers |
| `cap_add: [specific]` | Add only needed caps | As required |
| `no-new-privileges:true` | Prevent privilege escalation | All containers |
| `user: "65534:65534"` | Run as nobody | Stateless services |
| `tmpfs` | Writable temp dirs | Where needed |

### Capability Reference

| Capability | Used By | Reason |
|------------|---------|--------|
| `NET_BIND_SERVICE` | Traefik, AdGuard, Nextcloud | Bind ports < 1024 |
| `NET_ADMIN` | Home Assistant, VPN | Network discovery |
| `NET_RAW` | Home Assistant | Raw sockets for mDNS |
| `SYS_ADMIN` | Home Assistant | Bluetooth management |
| `SYS_PTRACE` | cAdvisor | Process inspection |
| `DAC_READ_SEARCH` | cAdvisor | File info reading |
| `CHOWN`, `SETUID`, `SETGID` | Databases, Nextcloud | File ownership |

---

## Secrets Management

### Secret Storage

| Secret Type | Storage | Notes |
|-------------|---------|-------|
| Credentials | `.env` file | Git-ignored, never commit |
| Terraform state | `terraform.tfstate` | Git-ignored, contains tunnel token |
| Cloudflare token | `.env` | Rotatable via Cloudflare dashboard |
| API keys | `.env` | Service-specific |

### Password Requirements

- **Minimum length**: 16 characters
- **Complexity**: Mixed case, numbers, symbols
- **Uniqueness**: Never reuse passwords across services
- **Storage**: Use a password manager

### Generating Secure Values

```bash
# 32-byte hex key (for encryption)
openssl rand -hex 32

# 24-character base64 password
openssl rand -base64 24

# 32-character alphanumeric
openssl rand -base64 32 | tr -dc 'a-zA-Z0-9' | head -c 32

# Using Python
python3 -c "import secrets; print(secrets.token_urlsafe(24))"
```

---

## Access Patterns

### Recommended: Zero Trust with Cloudflare Access

1. **Enable Cloudflare Access** for all externally exposed services
2. Configure identity provider (Google, GitHub, etc.)
3. Create access policies per service
4. Require MFA for all users

### Emergency Access

If Cloudflare Tunnel is down:
1. SSH directly to server
2. Use SSH tunnels for service access
3. Services bound to localhost remain accessible

---

## Intentional Trade-offs

### Services Requiring Host Network

| Service | Reason | Risk Mitigation |
|---------|--------|-----------------|
| Home Assistant | mDNS, device discovery | Capabilities limited |
| AdGuard | DNS port 53 | Minimal capabilities |
| AirConnect | mDNS for AirPlay | Minimal capabilities |

### Services Requiring Elevated Privileges

| Service | Privilege | Reason | Alternative |
|---------|-----------|--------|-------------|
| Home Assistant | `SYS_ADMIN` | Bluetooth | Disable BT integration |
| cAdvisor | `SYS_PTRACE` | Container metrics | Use Docker's built-in metrics |

### Left Intentionally Open for Simplicity

| Item | Current State | Production Recommendation |
|------|---------------|---------------------------|
| Traefik Dashboard | Disabled | Keep disabled or add auth |
| Prometheus Auth | Basic auth | Add OAuth2 proxy |
| Internal network | Bridge mode | Consider overlay/VXLAN |

---

## Incident Response

### Signs of Compromise

- Unexpected containers running
- Modified configuration files
- Unusual network traffic
- Failed login attempts in logs
- New user accounts

### Response Steps

1. **Isolate**: Disconnect from network if possible
2. **Preserve**: Don't modify evidence
3. **Rotate**: Change all credentials
4. **Rebuild**: Redeploy from known-good state
5. **Monitor**: Enhanced logging after recovery

### Log Locations

```bash
# Traefik access logs
./traefik/logs/access.log

# Docker container logs
docker compose logs <service>

# System logs
journalctl -u docker
```

---

## Security Checklist

### Initial Setup

- [ ] All passwords generated (not defaults)
- [ ] `.env` file not in git
- [ ] SSH key authentication enabled
- [ ] SSH password authentication disabled
- [ ] Firewall configured (UFW)
- [ ] Fail2ban installed (optional)

### Ongoing Maintenance

- [ ] Container images updated monthly
- [ ] Check for CVEs in dependencies
- [ ] Review access logs periodically
- [ ] Rotate credentials annually
- [ ] Test backup restoration
- [ ] Verify Cloudflare Access policies

### Before Exposing Externally

- [ ] Enable Cloudflare Access
- [ ] Enable 2FA on all services
- [ ] Review service exposure matrix
- [ ] Test rate limiting
- [ ] Verify HTTPS/HSTS headers

---

## Reporting Security Issues

If you discover a security vulnerability in this repository:

1. **Do not** open a public issue
2. Contact the maintainer directly
3. Provide detailed reproduction steps
4. Allow reasonable time for a fix

---

## References

- [Docker Security Best Practices](https://docs.docker.com/engine/security/)
- [Traefik Security Headers](https://doc.traefik.io/traefik/middlewares/http/headers/)
- [Cloudflare Zero Trust](https://developers.cloudflare.com/cloudflare-one/)
- [OWASP Docker Security](https://cheatsheetseries.owasp.org/cheatsheets/Docker_Security_Cheat_Sheet.html)
- [CIS Docker Benchmark](https://www.cisecurity.org/benchmark/docker)

