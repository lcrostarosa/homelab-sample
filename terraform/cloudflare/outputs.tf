# Terraform Outputs
# Values needed for docker-compose and verification

# =============================================================================
# Tunnel Information
# =============================================================================

output "tunnel_id" {
  description = "The ID of the Cloudflare Tunnel"
  value       = cloudflare_tunnel.homelab.id
}

output "tunnel_name" {
  description = "The name of the Cloudflare Tunnel"
  value       = cloudflare_tunnel.homelab.name
}

output "tunnel_token" {
  description = "The tunnel token for cloudflared connector (use in CLOUDFLARE_TUNNEL_TOKEN env var)"
  value       = cloudflare_tunnel.homelab.tunnel_token
  sensitive   = true
}

output "tunnel_cname" {
  description = "The CNAME target for DNS records"
  value       = "${cloudflare_tunnel.homelab.id}.cfargotunnel.com"
}

# =============================================================================
# DNS Records
# =============================================================================

output "dns_records" {
  description = "Map of created DNS records"
  value = {
    for k, v in cloudflare_record.services : k => {
      hostname = "${v.name}.${var.domain}"
      type     = v.type
      content  = v.content
      proxied  = v.proxied
    }
  }
}

# =============================================================================
# Service URLs (for reference)
# =============================================================================

output "service_urls" {
  description = "Public URLs for all enabled services"
  value = {
    for k, v in local.enabled_services : k => "https://${v.subdomain}.${var.domain}"
  }
}

# =============================================================================
# Zone Information
# =============================================================================

output "zone_name" {
  description = "The domain/zone name"
  value       = data.cloudflare_zone.domain.name
}

# =============================================================================
# Helper: Docker Compose Environment
# =============================================================================

output "docker_env_snippet" {
  description = "Snippet to add to .env file for docker-compose"
  value       = "CLOUDFLARE_TUNNEL_TOKEN=${cloudflare_tunnel.homelab.tunnel_token}"
  sensitive   = true
}

