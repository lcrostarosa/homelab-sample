# Main Terraform Configuration
# Manages Cloudflare Tunnel and DNS for homelab services

# =============================================================================
# Local Variables
# =============================================================================

locals {
  # Merge default services with additional services
  all_services = merge(var.services, var.additional_services)
  
  # Filter to only enabled services
  enabled_services = {
    for k, v in local.all_services : k => v if v.enabled
  }
  
  # Generate tunnel secret if not provided
  tunnel_secret = var.tunnel_secret != "" ? var.tunnel_secret : random_id.tunnel_secret[0].b64_std
}

# =============================================================================
# Random Secret Generation (if not provided)
# =============================================================================

resource "random_id" "tunnel_secret" {
  count       = var.tunnel_secret == "" ? 1 : 0
  byte_length = 32
}

# =============================================================================
# Cloudflare Tunnel
# =============================================================================

resource "cloudflare_tunnel" "homelab" {
  account_id = var.cloudflare_account_id
  name       = var.tunnel_name
  secret     = local.tunnel_secret
}

# =============================================================================
# Tunnel Configuration (Ingress Rules)
# =============================================================================

resource "cloudflare_tunnel_config" "homelab" {
  account_id = var.cloudflare_account_id
  tunnel_id  = cloudflare_tunnel.homelab.id

  config {
    # Dynamic ingress rules for each enabled service
    dynamic "ingress_rule" {
      for_each = local.enabled_services
      content {
        hostname = "${ingress_rule.value.subdomain}.${var.domain}"
        service  = ingress_rule.value.service_url
        
        origin_request {
          no_tls_verify = ingress_rule.value.no_tls_verify
          # Pass original host header to backend
          http_host_header = "${ingress_rule.value.subdomain}.${var.domain}"
        }
      }
    }

    # Catch-all rule (required - must be last)
    ingress_rule {
      service = "http_status:404"
    }
  }
}

# =============================================================================
# DNS Records (CNAME to Tunnel)
# =============================================================================

resource "cloudflare_record" "services" {
  for_each = local.enabled_services

  zone_id = var.cloudflare_zone_id
  name    = each.value.subdomain
  type    = "CNAME"
  content = "${cloudflare_tunnel.homelab.id}.cfargotunnel.com"
  proxied = true  # Must be proxied for tunnel to work
  ttl     = 1     # Auto TTL when proxied
  comment = "Managed by Terraform - ${each.key} service"
}

# =============================================================================
# Data Sources (for reference/validation)
# =============================================================================

data "cloudflare_zone" "domain" {
  zone_id = var.cloudflare_zone_id
}

