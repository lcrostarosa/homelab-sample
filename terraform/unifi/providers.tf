# =============================================================================
# UniFi Terraform Configuration
# =============================================================================
# ⚠️ EXPERIMENTAL - Uses community provider
# See README.md for important warnings and best practices

terraform {
  required_version = ">= 1.0"

  required_providers {
    unifi = {
      source  = "filipowm/unifi"
      version = "~> 0.41"
    }
  }
}

# =============================================================================
# UniFi Provider Configuration
# =============================================================================

provider "unifi" {
  username = var.unifi_username
  password = var.unifi_password
  api_url  = var.unifi_api_url
  
  # Set to true if using self-signed certificate
  allow_insecure = var.unifi_allow_insecure
  
  # Site name (usually "default")
  site = var.unifi_site
}
