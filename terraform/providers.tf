# Terraform and Provider Configuration
# Manages Cloudflare resources for homelab infrastructure

terraform {
  required_version = ">= 1.0"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }

  # Optional: Configure backend for remote state
  # Uncomment and configure if you want to store state remotely
  # backend "s3" {
  #   bucket = "your-terraform-state-bucket"
  #   key    = "homelab/terraform.tfstate"
  #   region = "us-east-1"
  # }
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

