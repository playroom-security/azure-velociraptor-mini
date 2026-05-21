################################################################################
# DNS Module Variables
################################################################################

variable "dns_zone_name" {
  description = "Name of the existing Azure DNS Zone (e.g., 'example.com')."
  type        = string
}

variable "dns_zone_resource_group_name" {
  description = <<-EOT
    Resource group containing the DNS zone.
    May differ from the Velociraptor RG if DNS is centrally managed.
  EOT
  type        = string
}

variable "server_public_ip" {
  description = "Public IP address of the Velociraptor server."
  type        = string
}

variable "client_public_ip" {
  description = "Public IP address of the Velociraptor client (Windows VM)."
  type        = string
}

variable "server_dns_name" {
  description = <<-EOT
    DNS A record name for the Velociraptor server (e.g., 'velo-server').
    Full FQDN will be: {server_dns_name}.{dns_zone_name}
  EOT
  type        = string
  default     = "velo-server"
}

variable "client_dns_name" {
  description = <<-EOT
    DNS A record name for the Velociraptor client (e.g., 'velo-client').
    Full FQDN will be: {client_dns_name}.{dns_zone_name}
  EOT
  type        = string
  default     = "velo-client"
}

variable "create_client_dns_record" {
  description = "Whether to create a DNS A record for the client VM."
  type        = bool
  default     = true
}

variable "dns_ttl" {
  description = "Time-to-live (seconds) for DNS records."
  type        = number
  default     = 300
}

variable "tags" {
  description = "Azure tags to apply to DNS records."
  type        = map(string)
  default     = {}
}
