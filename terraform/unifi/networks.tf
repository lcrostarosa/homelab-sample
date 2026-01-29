# =============================================================================
# UniFi Network (VLAN) Configuration
# =============================================================================

resource "unifi_network" "vlans" {
  for_each = { for k, v in var.vlans : k => v if v.enabled }

  name    = each.value.name
  purpose = each.value.purpose

  # VLAN configuration
  vlan_id = each.value.id

  # Subnet configuration
  subnet = "192.168.${each.value.subnet}.0/24"

  # DHCP configuration
  dhcp_enabled = true
  dhcp_start   = "192.168.${each.value.subnet}.${each.value.dhcp_start}"
  dhcp_stop    = "192.168.${each.value.subnet}.${each.value.dhcp_stop}"
  dhcp_v6_dns_auto = false

  # Gateway (router)
  # The gateway is automatically set to .1 of the subnet

  # Domain name for DHCP
  domain_name = "${lower(each.value.name)}.local"

  # IPv6
  ipv6_interface_type = "none"
}

# =============================================================================
# Output Network IDs (for reference)
# =============================================================================

output "network_ids" {
  description = "Map of VLAN names to network IDs"
  value = {
    for k, v in unifi_network.vlans : k => v.id
  }
}

output "network_subnets" {
  description = "Map of VLAN names to subnets"
  value = {
    for k, v in unifi_network.vlans : k => v.subnet
  }
}
