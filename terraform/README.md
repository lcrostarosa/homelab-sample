# Cloudflare Tunnel Terraform Configuration

This Terraform configuration manages Cloudflare DNS and Tunnel resources for the homelab infrastructure.

## Architecture

```
Browser → Cloudflare (HTTPS) → cloudflared container → Traefik (port 80) → Home Assistant (port 8123)
                                                          ↓
                                                    Adds X-Forwarded-Proto: https
```

Traefik adds the `X-Forwarded-Proto: https` header so Home Assistant correctly sets cookies for authenticated sessions.

## Prerequisites

1. **Cloudflare Account** with a domain configured
2. **Terraform** v1.0+ installed
3. **Cloudflare API Token** with the following permissions:
   - Zone:DNS:Edit
   - Account:Cloudflare Tunnel:Edit
   - Account:Cloudflare Tunnel:Read

### Creating the API Token

1. Go to [Cloudflare API Tokens](https://dash.cloudflare.com/profile/api-tokens)
2. Click "Create Token"
3. Use "Create Custom Token"
4. Add these permissions:
   - **Zone** > **DNS** > **Edit**
   - **Account** > **Cloudflare Tunnel** > **Edit**
   - **Account** > **Cloudflare Tunnel** > **Read**
5. Under "Zone Resources", select your domain
6. Under "Account Resources", select your account
7. Click "Continue to summary" > "Create Token"
8. Copy the token (you won't see it again!)

### Finding Your Account ID and Zone ID

**Account ID:**
- Go to [Cloudflare Dashboard](https://dash.cloudflare.com/)
- The Account ID is in the URL: `dash.cloudflare.com/<ACCOUNT_ID>/...`
- Or find it in: Account Home > Workers & Pages > Overview (right sidebar)

**Zone ID:**
- Go to your domain's Overview page
- Find "Zone ID" in the right sidebar under "API"

## Quick Start

```bash
# From the repo root
cd terraform

# 1. Copy and configure variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# 2. Initialize Terraform
terraform init

# 3. Preview changes
terraform plan

# 4. Apply configuration
terraform apply

# 5. Get the tunnel token for docker-compose
terraform output -raw tunnel_token
```

Or use the Makefile targets from the repo root:

```bash
make tf-init    # Initialize Terraform
make tf-plan    # Preview changes
make tf-apply   # Apply changes
make tf-token   # Output tunnel token
```

## Updating Docker Compose

After applying Terraform, update your `.env` file with the new tunnel token:

```bash
# Method 1: Manually copy the token
terraform output -raw tunnel_token
# Then edit .env and update CLOUDFLARE_TUNNEL_TOKEN

# Method 2: Use the update script
make tf-update-env

# Method 3: Full deployment with new token
make tf-apply
make tf-update-env
make deploy
```

## Configuration

### terraform.tfvars

Copy `terraform.tfvars.example` to `terraform.tfvars` and configure:

```hcl
# Required
cloudflare_api_token  = "your-api-token"
cloudflare_account_id = "your-account-id"
cloudflare_zone_id    = "your-zone-id"

# Domain configuration
domain      = "example.com"
tunnel_name = "homelab-tunnel"

# Services to expose
services = {
  hassio = {
    subdomain   = "hassio"
    service_url = "http://traefik:80"
    enabled     = true
  }
}
```

### Adding More Services

To expose additional services, add them to `additional_services`:

```hcl
additional_services = {
  homarr = {
    subdomain   = "dashboard"
    service_url = "http://traefik:80"
    enabled     = true
  }
  portainer = {
    subdomain   = "portainer"
    service_url = "http://traefik:80"
    enabled     = true
  }
}
```

Then add corresponding Traefik routes in `traefik/dynamic/`:

```yaml
# traefik/dynamic/homarr.yml
http:
  routers:
    homarr:
      rule: "Host(`dashboard.example.com`)"
      service: homarr
      entrypoints:
        - web
      middlewares:
        - hassio-headers
      priority: 10

  services:
    homarr:
      loadBalancer:
        servers:
          - url: "http://homarr:7575"
```

## Migration from Manual Tunnel

If you have an existing manually-created tunnel:

### Option 1: Create New Tunnel (Recommended)

1. Apply Terraform to create a new tunnel:
   ```bash
   terraform apply
   ```

2. Update `.env` with the new token:
   ```bash
   terraform output -raw tunnel_token
   # Update .env with new CLOUDFLARE_TUNNEL_TOKEN
   ```

3. Restart cloudflared:
   ```bash
   docker compose restart cloudflared
   ```

4. Delete the old tunnel from Cloudflare dashboard

### Option 2: Import Existing Tunnel

If you want to import your existing tunnel into Terraform state:

```bash
# Find your tunnel ID from Cloudflare dashboard or:
# https://dash.cloudflare.com/<account_id>/access/tunnels

# Import the tunnel
terraform import cloudflare_tunnel.homelab <account_id>/<tunnel_id>

# Note: You'll need to provide the tunnel secret in terraform.tfvars
# The secret is the base64-encoded value you used when creating the tunnel
```

> **Warning**: Importing requires knowing the original tunnel secret. If you don't have it, create a new tunnel instead.

## Outputs

After applying, Terraform provides useful outputs:

```bash
# Tunnel token for docker-compose
terraform output -raw tunnel_token

# All service URLs
terraform output service_urls

# DNS records created
terraform output dns_records

# Full docker env snippet
terraform output -raw docker_env_snippet
```

## Troubleshooting

### Cookies not being set

1. Verify Traefik is adding headers:
   ```bash
   curl -v http://localhost:80 2>&1 | grep -i x-forwarded
   ```

2. Check Home Assistant logs for proxy warnings:
   ```bash
   docker compose logs hassio | grep -i proxy
   ```

3. Verify `configuration.yaml` has trusted proxies configured:
   ```yaml
   http:
     use_x_forwarded_for: true
     trusted_proxies:
       - 172.16.0.0/12
       - 172.17.0.0/16
       - 10.0.0.0/8
       - 192.168.0.0/16
   ```

### Tunnel not connecting

1. Check cloudflared logs:
   ```bash
   docker compose logs cloudflared
   ```

2. Verify the token matches:
   ```bash
   terraform output -raw tunnel_token
   # Compare with CLOUDFLARE_TUNNEL_TOKEN in .env
   ```

3. Check tunnel status in Cloudflare dashboard

### DNS not resolving

1. Verify DNS record exists:
   ```bash
   dig hassio.example.com
   ```

2. Check Cloudflare DNS settings - ensure it's proxied (orange cloud)

## Security Notes

- **Never commit `terraform.tfvars`** - it contains sensitive credentials
- The `.gitignore` should exclude:
  - `terraform.tfvars`
  - `*.tfstate`
  - `*.tfstate.backup`
  - `.terraform/`
- Consider using Terraform Cloud or a remote backend for state management in production

## File Structure

```
terraform/
├── providers.tf            # Terraform and Cloudflare provider config
├── variables.tf            # Input variable definitions
├── main.tf                 # Main resources (tunnel, DNS, config)
├── outputs.tf              # Output values
├── terraform.tfvars.example # Example configuration
└── README.md               # This file
```

## References

- [Cloudflare Terraform Provider](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs)
- [Cloudflare Tunnel Documentation](https://developers.cloudflare.com/cloudflare-one/connections/connect-apps/)
- [Home Assistant HTTP Configuration](https://www.home-assistant.io/integrations/http/)
- [Traefik Documentation](https://doc.traefik.io/traefik/)

