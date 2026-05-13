################################################################################
# Module: windows_vm — Outputs
################################################################################

output "vm_id" {
  description = "Resource ID of the Windows virtual machine."
  value       = azurerm_windows_virtual_machine.this.id
}

output "vm_name" {
  description = "Name of the Windows virtual machine."
  value       = azurerm_windows_virtual_machine.this.name
}

output "admin_username" {
  description = "Local administrator username on the Windows VM."
  value       = azurerm_windows_virtual_machine.this.admin_username
}
