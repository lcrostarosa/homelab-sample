# =============================================================================
# UniFi Terraform Outputs
# =============================================================================

output "vlan_summary" {
  description = "Summary of configured VLANs"
  value = {
    for k, v in unifi_network.vlans : k => {
      name   = v.name
      vlan   = v.vlan_id
      subnet = v.subnet
      dhcp   = "${v.dhcp_start} - ${v.dhcp_stop}"
    }
  }
}

output "firewall_groups" {
  description = "Firewall group IDs"
  value = {
    iot_networks      = unifi_firewall_group.iot_networks.id
    secure_networks   = unifi_firewall_group.secure_networks.id
    internal_networks = unifi_firewall_group.internal_networks.id
  }
}
