# =============================================================================
# UniFi Variables
# =============================================================================

# =============================================================================
# Authentication
# =============================================================================

variable "unifi_username" {
  description = "UniFi controller username (must be local account, not SSO)"
  type        = string
}

variable "unifi_password" {
  description = "UniFi controller password"
  type        = string
  sensitive   = true
}

variable "unifi_api_url" {
  description = "UniFi controller URL (e.g., https://192.168.1.1:8443)"
  type        = string
}

variable "unifi_allow_insecure" {
  description = "Allow insecure HTTPS connections (for self-signed certs)"
  type        = bool
  default     = true
}

variable "unifi_site" {
  description = "UniFi site name"
  type        = string
  default     = "default"
}

# =============================================================================
# Network Configuration
# =============================================================================

variable "lan_subnet" {
  description = "Base subnet for LAN (first 3 octets)"
  type        = string
  default     = "192.168.1"
}

variable "vlans" {
  description = "VLAN configuration"
  type = map(object({
    id          = number
    name        = string
    purpose     = string
    subnet      = string  # Third octet or full /24 network
    dhcp_start  = optional(number, 100)
    dhcp_stop   = optional(number, 254)
    enabled     = optional(bool, true)
  }))
  
  default = {
    default = {
      id      = 1
      name    = "Default"
      purpose = "corporate"
      subnet  = "1"  # 192.168.1.0/24
    }
    iot = {
      id      = 10
      name    = "IoT"
      purpose = "corporate"
      subnet  = "10"  # 192.168.10.0/24
    }
    guest = {
      id      = 20
      name    = "Guest"
      purpose = "guest"
      subnet  = "20"  # 192.168.20.0/24
    }
    servers = {
      id      = 30
      name    = "Servers"
      purpose = "corporate"
      subnet  = "30"  # 192.168.30.0/24
    }
    secure = {
      id      = 40
      name    = "Secure"
      purpose = "corporate"
      subnet  = "40"  # 192.168.40.0/24
    }
  }
}

# =============================================================================
# WiFi Configuration
# =============================================================================

variable "wifi_networks" {
  description = "WiFi network configuration"
  type = map(object({
    ssid           = string
    passphrase     = string
    vlan_id        = number
    wpa3_support   = optional(bool, true)
    hide_ssid      = optional(bool, false)
    enabled        = optional(bool, true)
  }))
  
  default = {
    main = {
      ssid       = "HomeNetwork"
      passphrase = "CHANGE_ME_MAIN"
      vlan_id    = 1
    }
    iot = {
      ssid        = "IoT-Network"
      passphrase  = "CHANGE_ME_IOT"
      vlan_id     = 10
      wpa3_support = false  # Many IoT devices don't support WPA3
    }
    guest = {
      ssid       = "Guest-Network"
      passphrase = "CHANGE_ME_GUEST"
      vlan_id    = 20
    }
  }
}
