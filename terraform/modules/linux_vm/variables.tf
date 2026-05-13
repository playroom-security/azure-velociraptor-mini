################################################################################
# Module: linux_vm — Input Variables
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
  description = "Tags to apply to the VM."
  type        = map(string)
  default     = {}
}

# ── VM Sizing ─────────────────────────────────────────────────────────────────

variable "vm_size" {
  description = <<-EOT
    Azure VM SKU for the Velociraptor server.
    Standard_D2s_v3 (2 vCPU / 8 GB RAM) supports ~1 000 endpoints.
    Scale up for larger deployments.
  EOT
  type        = string
  default     = "Standard_D2s_v3"
}

variable "os_disk_size_gb" {
  description = "OS disk size in GB. 64 GB is sufficient for the server binary and config."
  type        = number
  default     = 64
}

# ── Authentication ────────────────────────────────────────────────────────────

variable "admin_username" {
  description = "Admin username for the Linux VM."
  type        = string
  default     = "azureadmin"
}

variable "ssh_public_key_path" {
  description = "Local path to the SSH public key file copied to the VM's authorized_keys."
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}
