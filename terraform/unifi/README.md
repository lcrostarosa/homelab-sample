# UniFi Terraform Module

⚠️ **EXPERIMENTAL** ⚠️

This module manages UniFi network infrastructure as code using the community Terraform provider.

## ⚠️ Important Warnings

### This is NOT an Official Ubiquiti Product

- Uses the **community** `filipowm/unifi` provider
- **NOT officially supported** by Ubiquiti
- API may change between UniFi controller versions
- Provider updates may lag behind UniFi updates

### Before Using

1. **BACKUP YOUR CONTROLLER** - Export settings from UniFi UI
2. Test in a non-production environment first
3. Start with `terraform plan` to review changes
4. Some features may not work with all UniFi versions

### Best Practices

- Use Terraform for **initial setup** only
- Manage day-to-day changes in UniFi UI
- Don't mix Terraform and UI changes to same resources
- Keep controller and provider versions compatible

## Features

This module configures:
- **VLANs** - Network segmentation (IoT, Guest, Servers, etc.)
- **WiFi Networks** - SSIDs with VLAN assignments
- **Firewall Rules** - Inter-VLAN traffic control

## Prerequisites

- UniFi Controller (self-hosted or Cloud Key)
- Local admin account (not SSO)
- Network access to controller
- Terraform >= 1.0

## Quick Start

1. Copy `terraform.tfvars.example` to `terraform.tfvars`:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. Edit `terraform.tfvars`:
   - Set controller URL and credentials
   - Adjust VLANs and networks as needed

3. Initialize Terraform:
   ```bash
   terraform init
   ```

4. Review changes (ALWAYS do this first):
   ```bash
   terraform plan
   ```

5. Apply changes:
   ```bash
   terraform apply
   ```

## Configuration

### VLANs

Default VLAN structure:

| VLAN ID | Name | Purpose | DHCP Range |
|---------|------|---------|------------|
| 1 | Default | Main LAN | .100-.254 |
| 10 | IoT | Smart home devices | .100-.254 |
| 20 | Guest | Guest WiFi | .100-.254 |
| 30 | Servers | Server infrastructure | .100-.254 |
| 40 | Secure | High-security devices | .100-.254 |

### Firewall Rules

Default inter-VLAN rules:
- ✅ IoT → Internet (allow)
- ❌ IoT → Servers/Secure (block)
- ❌ Guest → All internal VLANs (block)
- ✅ Servers → All (allow)
- ✅ Secure → All (allow)

### WiFi Networks

Default networks:

| SSID | VLAN | WPA Mode | Purpose |
|------|------|----------|---------|
| HomeNetwork | Default | WPA2/WPA3 | Main WiFi |
| IoT-Network | IoT | WPA2 | Smart devices |
| Guest-Network | Guest | WPA2/WPA3 | Visitors |

## Provider Compatibility

Tested with:
- UniFi Controller 7.x, 8.x
- Provider version ~> 0.41

May work with other versions but not guaranteed.

## Troubleshooting

### Authentication Failed
- Ensure using local account (not Ubiquiti SSO)
- Check controller URL includes port (typically :8443)
- Verify credentials are correct

### Resource Already Exists
UniFi doesn't allow duplicate names. Either:
- Import existing resource: `terraform import unifi_network.iot <network-id>`
- Rename in UI first, then apply Terraform

### Provider Errors After Controller Update
- Check for provider updates
- Pin provider version if needed
- Fall back to UI management

### State Drift
If UI changes don't match Terraform state:
```bash
terraform refresh
terraform plan
```

## Importing Existing Resources

To manage existing UniFi resources:

```bash
# Get resource IDs from UniFi API or UI
terraform import unifi_network.iot <network-id>
terraform import unifi_wlan.main_wifi <wlan-id>
```

## Cleanup

To remove Terraform management without deleting resources:
```bash
terraform state rm unifi_network.iot
```

To destroy all resources (WARNING: will break network!):
```bash
terraform destroy
```

## Resources

- [Provider Documentation](https://registry.terraform.io/providers/filipowm/unifi/latest/docs)
- [UniFi API Documentation](https://ubntwiki.com/products/software/unifi-controller/api)
- [UniFi Community Forums](https://community.ui.com/)
