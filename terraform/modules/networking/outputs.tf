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

output "server_lb_public_ip" {
  description = "Public IP address of the Azure Load Balancer for Velociraptor server traffic."
  value       = var.load_balancer_enabled ? azurerm_public_ip.server_lb[0].ip_address : null
}

output "server_agw_public_ip" {
  description = "Public IP address of the Azure Application Gateway for Velociraptor server traffic."
  value       = var.application_gateway_enabled ? azurerm_public_ip.server_agw[0].ip_address : null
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

output "management_nic_id" {
  description = "Resource ID of the management NIC — passed to the management VM module."
  value       = azurerm_network_interface.management.id
}

output "management_private_ip" {
  description = "Private IP address of the management VM."
  value       = azurerm_network_interface.management.private_ip_address
}
