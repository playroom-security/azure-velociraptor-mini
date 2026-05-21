output "resource_group_name" {
  description = "Resource group containing the Terraform state storage account."
  value       = azurerm_resource_group.tfstate.name
}

output "storage_account_name" {
  description = "Storage account name for Terraform state."
  value       = azurerm_storage_account.tfstate.name
}

output "container_name" {
  description = "Blob container name for Terraform state."
  value       = azurerm_storage_container.tfstate.name
}

output "backend_conf" {
  description = <<-EOT
    Ready-to-use backend.conf content.
    Pipe directly to file: terraform output -raw backend_conf > ../backend.conf
  EOT
  value       = <<-EOT
    resource_group_name  = "${azurerm_resource_group.tfstate.name}"
    storage_account_name = "${azurerm_storage_account.tfstate.name}"
    container_name       = "${azurerm_storage_container.tfstate.name}"
    key                  = "velociraptor/terraform.tfstate"
  EOT
}
