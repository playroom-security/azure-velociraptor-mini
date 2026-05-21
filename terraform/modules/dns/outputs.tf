################################################################################
# DNS Module Outputs
################################################################################

output "dns_zone_name" {
  description = "Name of the Azure DNS zone."
  value       = data.azurerm_dns_zone.main.name
}

output "dns_zone_id" {
  description = "Resource ID of the Azure DNS zone."
  value       = data.azurerm_dns_zone.main.id
}

output "server_fqdn" {
  description = "Fully-qualified domain name of the Velociraptor server."
  value       = "${azurerm_dns_a_record.server.name}.${data.azurerm_dns_zone.main.name}"
}

output "client_fqdn" {
  description = "Fully-qualified domain name of the Velociraptor client."
  value       = var.create_client_dns_record ? "${azurerm_dns_a_record.client[0].name}.${data.azurerm_dns_zone.main.name}" : null
}

output "server_dns_record_id" {
  description = "Resource ID of the server A record."
  value       = azurerm_dns_a_record.server.id
}

output "client_dns_record_id" {
  description = "Resource ID of the client A record (if created)."
  value       = var.create_client_dns_record ? azurerm_dns_a_record.client[0].id : null
}
