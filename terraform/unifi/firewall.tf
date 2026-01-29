# =============================================================================
# UniFi Firewall Rules
# =============================================================================
# Inter-VLAN firewall rules for network segmentation
#
# Default policy: Allow all intra-VLAN, block inter-VLAN
# These rules create explicit allows/denies for inter-VLAN traffic

# =============================================================================
# Rule Groups
# =============================================================================

resource "unifi_firewall_group" "iot_networks" {
  name = "IoT Networks"
  type = "address-group"
  
  members = [
    "192.168.10.0/24"  # IoT VLAN
  ]
}

resource "unifi_firewall_group" "secure_networks" {
  name = "Secure Networks"
  type = "address-group"
  
  members = [
    "192.168.30.0/24",  # Servers
    "192.168.40.0/24"   # Secure
  ]
}

resource "unifi_firewall_group" "internal_networks" {
  name = "All Internal Networks"
  type = "address-group"
  
  members = [
    "192.168.1.0/24",   # Default
    "192.168.10.0/24",  # IoT
    "192.168.20.0/24",  # Guest
    "192.168.30.0/24",  # Servers
    "192.168.40.0/24"   # Secure
  ]
}

# =============================================================================
# Firewall Rules
# =============================================================================

# Block IoT from accessing Servers and Secure networks
resource "unifi_firewall_rule" "block_iot_to_secure" {
  name    = "Block IoT to Secure Networks"
  action  = "drop"
  ruleset = "LAN_IN"

  rule_index = 2001

  protocol = "all"

  src_firewall_group_ids = [unifi_firewall_group.iot_networks.id]
  dst_firewall_group_ids = [unifi_firewall_group.secure_networks.id]

  state_established = false
  state_related     = false
}

# Block Guest from accessing all internal networks
resource "unifi_firewall_rule" "block_guest_to_internal" {
  name    = "Block Guest to Internal"
  action  = "drop"
  ruleset = "LAN_IN"

  rule_index = 2002

  protocol = "all"

  src_address = "192.168.20.0/24"  # Guest VLAN
  dst_firewall_group_ids = [unifi_firewall_group.internal_networks.id]

  state_established = false
  state_related     = false
}

# Allow established/related traffic (should be early in the chain)
resource "unifi_firewall_rule" "allow_established" {
  name    = "Allow Established/Related"
  action  = "accept"
  ruleset = "LAN_IN"

  rule_index = 1000

  protocol = "all"

  state_established = true
  state_related     = true
}

# =============================================================================
# Notes
# =============================================================================
# 
# UniFi default behavior:
# - Allow all traffic within the same VLAN
# - Allow all traffic to/from WAN (internet)
# - These rules modify inter-VLAN behavior
#
# Rule order matters! Lower rule_index = higher priority
#
# Common rule_index ranges:
# - 1000-1999: Allow rules (established, admin access)
# - 2000-2999: Block rules (isolation)
# - 3000+: Specific service rules
