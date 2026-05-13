################################################################################
# Module: resource_group — Outputs
################################################################################

output "name" {
  description = "Name of the created resource group."
  value       = azurerm_resource_group.this.name
}

output "location" {
  description = "Azure region of the resource group."
  value       = azurerm_resource_group.this.location
}

output "suffix" {
  description = "Random suffix appended to all resource names in this deployment."
  value       = random_string.suffix.result
}
