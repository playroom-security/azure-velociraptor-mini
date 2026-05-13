################################################################################
# Module: linux_vm — Outputs
################################################################################

output "vm_id" {
  description = "Resource ID of the Linux virtual machine."
  value       = azurerm_linux_virtual_machine.this.id
}

output "vm_name" {
  description = "Name of the Linux virtual machine."
  value       = azurerm_linux_virtual_machine.this.name
}

output "admin_username" {
  description = "Admin username configured on the Linux VM."
  value       = azurerm_linux_virtual_machine.this.admin_username
}
