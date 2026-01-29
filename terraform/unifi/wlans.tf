# =============================================================================
# UniFi WiFi Network (WLAN) Configuration
# =============================================================================

resource "unifi_wlan" "wifi" {
  for_each = { for k, v in var.wifi_networks : k => v if v.enabled }

  name = each.value.ssid
  
  # Security
  security         = "wpapsk"
  passphrase       = each.value.passphrase
  wpa3_support     = each.value.wpa3_support
  wpa3_transition  = each.value.wpa3_support  # Allow WPA2/WPA3 mixed mode
  
  # VLAN assignment
  network_id = unifi_network.vlans[
    [for k, v in var.vlans : k if v.id == each.value.vlan_id][0]
  ].id

  # Visibility
  hide_ssid = each.value.hide_ssid

  # PMF (Protected Management Frames)
  # Required for WPA3, optional for WPA2
  pmf_mode = each.value.wpa3_support ? "required" : "optional"

  # Fast roaming (802.11r) - good for multiple APs
  fast_roaming_enabled = true

  # Band steering - prefer 5GHz
  # Uncomment if you have dual-band APs
  # minimum_data_rate_5g_kbps = 6000

  # AP groups (uncomment to limit to specific APs)
  # ap_group_ids = [unifi_ap_group.main.id]

  # Schedule (uncomment to disable at certain times)
  # schedule = [{
  #   day_of_week = "mon"
  #   start_hour  = 8
  #   stop_hour   = 22
  # }]
}

# =============================================================================
# Outputs
# =============================================================================

output "wifi_networks" {
  description = "Configured WiFi networks"
  value = {
    for k, v in unifi_wlan.wifi : k => {
      ssid     = v.name
      vlan     = var.wifi_networks[k].vlan_id
      wpa3     = v.wpa3_support
      hidden   = v.hide_ssid
    }
  }
}
