# Input Variables
# Configure these in terraform.tfvars or via environment variables (TF_VAR_*)

# =============================================================================
# Cloudflare Authentication
# =============================================================================

variable "cloudflare_api_token" {
  description = "Cloudflare API token with DNS and Tunnel permissions"
  type        = string
  sensitive   = true
}

variable "cloudflare_account_id" {
  description = "Cloudflare Account ID (found in dashboard URL or account settings)"
  type        = string
}

variable "cloudflare_zone_id" {
  description = "Cloudflare Zone ID for the domain (found in domain overview)"
  type        = string
}

# =============================================================================
# Domain Configuration
# =============================================================================

variable "domain" {
  description = "Base domain name (e.g., example.com)"
  type        = string
}

# =============================================================================
# Tunnel Configuration
# =============================================================================

variable "tunnel_name" {
  description = "Name for the Cloudflare Tunnel"
  type        = string
  default     = "homelab-tunnel"
}

variable "tunnel_secret" {
  description = "Secret for the tunnel (32+ byte random string, base64 encoded). If not provided, Terraform will generate one."
  type        = string
  default     = ""
  sensitive   = true
}

# =============================================================================
# Services Configuration
# Defines the services exposed through the tunnel
# =============================================================================

variable "services" {
  description = "Map of services to expose through the tunnel"
  type = map(object({
    subdomain     = string                  # Subdomain (e.g., "hassio" for hassio.example.com)
    service_url   = string                  # Internal service URL (e.g., "http://traefik:80")
    enabled       = optional(bool, true)
    no_tls_verify = optional(bool, false)   # Skip TLS verification for internal services
  }))

  default = {
    hassio = {
      subdomain   = "hassio"
      service_url = "http://traefik:80"
      enabled     = true
    }
  }
}

# =============================================================================
# Optional: Additional Services (for future expansion)
# =============================================================================

variable "additional_services" {
  description = "Additional services to expose (for future expansion)"
  type = map(object({
    subdomain     = string
    service_url   = string
    enabled       = optional(bool, true)
    no_tls_verify = optional(bool, false)
  }))

  default = {}
}

