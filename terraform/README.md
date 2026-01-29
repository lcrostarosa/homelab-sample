# Terraform Modules

Infrastructure as Code for homelab networking.

## Modules

### [cloudflare/](./cloudflare/)
Manages Cloudflare Tunnel and DNS for secure remote access.
- Cloudflare Tunnel configuration
- DNS records for all services
- Zero Trust integration ready

### [unifi/](./unifi/) ⚠️ EXPERIMENTAL
Manages UniFi network infrastructure.
- VLANs and network segmentation
- WiFi networks with VLAN assignments
- Inter-VLAN firewall rules

**Warning:** Uses community provider. Read the README before using.

## Quick Start

### Cloudflare Module

```bash
cd cloudflare
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
terraform init
terraform plan
terraform apply
```

### UniFi Module

```bash
cd unifi
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
# ⚠️ BACKUP YOUR UNIFI CONTROLLER FIRST!
terraform init
terraform plan  # Always review carefully
terraform apply
```

## State Management

By default, state is stored locally. For team use, configure remote state:

```hcl
# In providers.tf
terraform {
  backend "s3" {
    bucket = "your-terraform-state"
    key    = "homelab/cloudflare.tfstate"
    region = "us-east-1"
  }
}
```

## Security Notes

- Never commit `terraform.tfvars` (contains secrets)
- Use environment variables for CI/CD: `TF_VAR_cloudflare_api_token=xxx`
- Review `terraform plan` output before applying
