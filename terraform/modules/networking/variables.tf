################################################################################
# Module: networking — Input Variables
################################################################################

variable "prefix" {
  description = "Naming prefix for all network resources (e.g. 'velo-dev')."
  type        = string
}

variable "location" {
  description = "Azure region in which to create network resources."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group to deploy network resources into."
  type        = string
}

variable "tags" {
  description = "Tags to apply to all network resources."
  type        = map(string)
  default     = {}
}

# ── Address Space ─────────────────────────────────────────────────────────────

variable "vnet_cidr" {
  description = "Address space for the Virtual Network (e.g. '10.10.0.0/16')."
  type        = string
  default     = "10.10.0.0/16"
}

variable "subnet_cidr" {
  description = "Address prefix for the primary subnet (e.g. '10.10.1.0/24')."
  type        = string
  default     = "10.10.1.0/24"
}

# ── Access Control ────────────────────────────────────────────────────────────

variable "admin_source_ip" {
  description = <<-EOT
    CIDR or IP allowed to reach admin ports:
      - SSH (22) on the Linux server
      - Velociraptor GUI (8889) on the Linux server
      - WinRM (5986) and RDP (3389) on the Windows client
    Use your public IP — e.g. "203.0.113.10/32". "0.0.0.0/0" for lab only.
  EOT
  type        = string
}

variable "client_source_ip" {
  description = <<-EOT
    CIDR allowed to reach Velociraptor Frontend port 8000 (client-to-server).
    In production, set this to your endpoints' subnet. "0.0.0.0/0" for lab.
  EOT
  type        = string
  default     = "0.0.0.0/0"
}

# ── Velociraptor Ports ────────────────────────────────────────────────────────

variable "velociraptor_frontend_port" {
  description = "TCP port the Velociraptor Frontend (client connections) listens on."
  type        = number
  default     = 8000
}

variable "velociraptor_gui_port" {
  description = "TCP port the Velociraptor Admin GUI listens on."
  type        = number
  default     = 8889
}

variable "load_balancer_enabled" {
  description = "Create an Azure Standard Load Balancer for Velociraptor GUI and frontend traffic."
  type        = bool
  default     = false
}

variable "application_gateway_enabled" {
  description = "Create an Azure Application Gateway for TLS termination and routing."
  type        = bool
  default     = false
}

variable "application_gateway_subnet_cidr" {
  description = "CIDR range for the Application Gateway subnet."
  type        = string
  default     = "10.10.2.0/24"
}

variable "application_gateway_certificate_name" {
  description = "Name used for the SSL certificate on the Application Gateway."
  type        = string
  default     = "velociraptor-server-cert"
}

variable "application_gateway_certificate_pfx_base64" {
  description = <<-EOT
    Base64-encoded PFX certificate data used by Application Gateway for TLS termination.
    Provide this when Application Gateway is enabled.
  EOT
  type        = string
  default     = ""
}

variable "application_gateway_certificate_password" {
  description = "Password for the base64-encoded PFX certificate used by Application Gateway."
  type        = string
  sensitive   = true
  default     = ""
}
