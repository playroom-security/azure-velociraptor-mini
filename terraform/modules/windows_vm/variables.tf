################################################################################
# Module: windows_vm — Input Variables
################################################################################

variable "prefix" {
  description = "Naming prefix for the VM and its OS disk."
  type        = string
}

variable "location" {
  description = "Azure region for the VM."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group in which to create the VM."
  type        = string
}

variable "nic_id" {
  description = "Resource ID of the NIC to attach to this VM (from the networking module)."
  type        = string
}

variable "tags" {
  description = "Tags to apply to the VM and its extension."
  type        = map(string)
  default     = {}
}

# ── VM Sizing ─────────────────────────────────────────────────────────────────

variable "vm_size" {
  description = "Azure VM SKU for the Windows client VM."
  type        = string
  default     = "Standard_D2s_v3"
}

variable "os_disk_size_gb" {
  description = "OS disk size in GB."
  type        = number
  default     = 128
}

# ── Authentication ────────────────────────────────────────────────────────────

variable "admin_username" {
  description = "Local administrator username for the Windows VM."
  type        = string
  default     = "azureadmin"
}

variable "admin_password" {
  description = <<-EOT
    Local administrator password for the Windows VM.
    Must satisfy Azure complexity: ≥12 characters, upper, lower, digit, special char.
  EOT
  type      = string
  sensitive = true
}
