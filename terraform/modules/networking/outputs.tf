################################################################################
# Module: networking — Outputs
################################################################################

# ── Server (Linux VM) ─────────────────────────────────────────────────────────

output "server_nic_id" {
  description = "Resource ID of the server NIC — passed to the linux_vm module."
  value       = azurerm_network_interface.server.id
}

output "server_public_ip" {
  description = "Public IP address of the Velociraptor server."
  value       = azurerm_public_ip.server.ip_address
}

output "server_private_ip" {
  description = "Private IP address of the Velociraptor server."
  value       = azurerm_network_interface.server.private_ip_address
}

# ── Client (Windows VM) ───────────────────────────────────────────────────────

output "client_nic_id" {
  description = "Resource ID of the client NIC — passed to the windows_vm module."
  value       = azurerm_network_interface.client.id
}

output "client_public_ip" {
  description = "Public IP address of the Windows client VM."
  value       = azurerm_public_ip.client.ip_address
}

output "client_private_ip" {
  description = "Private IP address of the Windows client VM."
  value       = azurerm_network_interface.client.private_ip_address
}
