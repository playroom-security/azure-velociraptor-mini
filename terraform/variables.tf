################################################################################
# Root Variables — Velociraptor on Azure
#
# These are the only values a user needs to set (in terraform.tfvars).
# Defaults are provided for everything except sensitive credentials and IPs.
################################################################################

# ── General ───────────────────────────────────────────────────────────────────

variable "project_name" {
  description = "Short identifier used in every resource name (e.g. 'velo')."
  type        = string
  default     = "velo"
}

variable "environment" {
  description = "Deployment environment — controls naming and tags."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Must be one of: dev, staging, prod."
  }
}

variable "location" {
  description = "Azure region for all resources (e.g. 'East US')."
  type        = string
  default     = "East US"
}

variable "extra_tags" {
  description = "Optional extra tags merged into the common tag set."
  type        = map(string)
  default     = {}
}

# ── Networking ────────────────────────────────────────────────────────────────

variable "vnet_cidr" {
  description = "Virtual Network address space."
  type        = string
  default     = "10.10.0.0/16"
}

variable "subnet_cidr" {
  description = "Primary subnet address prefix."
  type        = string
  default     = "10.10.1.0/24"
}

variable "admin_source_ip" {
  description = <<-EOT
    CIDR allowed to reach admin ports: SSH (22), WinRM (5986), RDP (3389),
    and Velociraptor GUI (8889).
    Set to your public IP — e.g. "203.0.113.10/32".
    "0.0.0.0/0" only for quick lab testing.
  EOT
  type        = string
  default     = "0.0.0.0/0"
}

variable "client_source_ip" {
  description = "CIDR allowed to reach Velociraptor Frontend port 8000."
  type        = string
  default     = "0.0.0.0/0"
}

# ── Velociraptor Ports ────────────────────────────────────────────────────────

variable "velociraptor_frontend_port" {
  description = "Port for Velociraptor client-to-server communications."
  type        = number
  default     = 8000
}

variable "velociraptor_gui_port" {
  description = "Port for the Velociraptor Admin GUI."
  type        = number
  default     = 8889
}

# ── Linux Server VM ───────────────────────────────────────────────────────────

variable "server_vm_size" {
  description = "Azure VM SKU for the Velociraptor server (Ubuntu 22.04)."
  type        = string
  default     = "Standard_D2s_v3"
}

variable "server_disk_size_gb" {
  description = "OS disk size (GB) for the Linux server VM."
  type        = number
  default     = 64
}

variable "management_vm_size" {
  description = "Azure VM SKU for the management (Ansible controller) VM."
  type        = string
  default     = "Standard_B1s"
}

variable "management_disk_size_gb" {
  description = "OS disk size (GB) for the management VM."
  type        = number
  default     = 30
}

variable "linux_admin_username" {
  description = "Admin username on the Linux server VM."
  type        = string
  default     = "azureadmin"
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key placed on the Linux VM."
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "ssh_private_key_path" {
  description = "Path to the SSH private key used by Ansible. Written into inventory.ini."
  type        = string
  default     = "~/.ssh/id_rsa"
}

# ── Windows Client VM ─────────────────────────────────────────────────────────

variable "client_vm_size" {
  description = "Azure VM SKU for the Windows client VM (Windows Server 2022)."
  type        = string
  default     = "Standard_D2s_v3"
}

variable "client_disk_size_gb" {
  description = "OS disk size (GB) for the Windows client VM."
  type        = number
  default     = 128
}

variable "windows_admin_username" {
  description = "Local administrator username on the Windows client VM."
  type        = string
  default     = "azureadmin"
}

variable "windows_admin_password" {
  description = <<-EOT
    Local administrator password on the Windows client VM.
    Azure requires: ≥12 chars, upper, lower, digit, and special character.
  EOT
  type        = string
  sensitive   = true
}

# ── Azure DNS (Optional, for production) ─────────────────────────────────────

variable "dns_zone_name" {
  description = <<-EOT
    Azure DNS zone name (e.g., 'example.com').
    Leave empty to skip DNS record creation.
    You must have already created this DNS zone in Azure.
  EOT
  type        = string
  default     = ""
}

variable "dns_zone_resource_group_name" {
  description = <<-EOT
    Resource group containing the DNS zone (may differ from the Velociraptor RG
    if DNS is centrally managed).
    Defaults to the Velociraptor resource group.
  EOT
  type        = string
  default     = ""
}

variable "server_dns_name" {
  description = "DNS subdomain for the server (e.g., 'velo-server'). Full FQDN will be server_dns_name.dns_zone_name."
  type        = string
  default     = "velo-server"
}

variable "client_dns_name" {
  description = "DNS subdomain for the client (e.g., 'velo-client'). Full FQDN will be client_dns_name.dns_zone_name."
  type        = string
  default     = "velo-client"
}

variable "create_client_dns_record" {
  description = "Whether to create a DNS A record for the client VM."
  type        = bool
  default     = false
}

variable "load_balancer_enabled" {
  description = "Whether to create an Azure Standard Load Balancer for Velociraptor GUI and frontend traffic."
  type        = bool
  default     = false
}

variable "application_gateway_enabled" {
  description = "Whether to create an Azure Application Gateway for SSL/TLS termination and web traffic routing."
  type        = bool
  default     = false
}

variable "application_gateway_subnet_cidr" {
  description = "CIDR range for the Application Gateway subnet. Must be inside the VNet address space."
  type        = string
  default     = "10.10.2.0/24"
}

variable "application_gateway_certificate_name" {
  description = "Name of the SSL certificate uploaded to the Application Gateway."
  type        = string
  default     = "velociraptor-server-cert"
}

variable "application_gateway_certificate_pfx_base64" {
  description = <<-EOT
    Base64-encoded PFX certificate data used by Application Gateway for TLS termination.
    If empty, Application Gateway will not be created.
  EOT
  type        = string
  default     = ""

  validation {
    condition     = !var.application_gateway_enabled || var.application_gateway_certificate_pfx_base64 != ""
    error_message = "application_gateway_certificate_pfx_base64 must be set when application_gateway_enabled is true."
  }
}

variable "application_gateway_certificate_password" {
  description = "Password for the base64-encoded PFX certificate used by Application Gateway."
  type        = string
  sensitive   = true
  default     = ""

  validation {
    condition     = !var.application_gateway_enabled || var.application_gateway_certificate_password != ""
    error_message = "application_gateway_certificate_password must be set when application_gateway_enabled is true."
  }
}
