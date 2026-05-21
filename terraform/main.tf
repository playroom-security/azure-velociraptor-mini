################################################################################
# Root Module — Velociraptor on Azure
#
# This file is intentionally thin. It only wires child modules together and
# handles cross-cutting concerns (provider config, locals, inventory output).
#
# Child modules (each in modules/<name>/):
#   ┌─────────────────┐
#   │  resource_group │  Creates the RG and a random naming suffix
#   └────────┬────────┘
#            │ name, location, suffix
#            ▼
#   ┌─────────────────┐
#   │   networking    │  VNet, Subnet, NSGs, PIPs, NICs
#   └────────┬────────┘
#            │ nic_ids, public_ips
#            ▼
#   ┌─────────────────┐   ┌─────────────────┐
#   │    linux_vm     │   │   windows_vm    │
#   │  (Velo Server)  │   │  (Velo Client)  │
#   └─────────────────┘   └─────────────────┘
################################################################################

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Recommended for team use — uncomment and fill in your storage details:
  # backend "azurerm" {
  #   resource_group_name  = "rg-terraform-state"
  #   storage_account_name = "stterraformstate"
  #   container_name       = "tfstate"
  #   key                  = "velociraptor/terraform.tfstate"
  # }
}

provider "azurerm" {
  features {
    virtual_machine {
      delete_os_disk_on_deletion     = true
      graceful_shutdown              = false
      skip_shutdown_and_force_delete = false
    }
  }
}

################################################################################
# Locals — shared values derived from input variables
################################################################################

locals {
  # Naming prefix used by every child module, e.g. "velo-dev"
  prefix = "${var.project_name}-${var.environment}"

  # Common tags merged into every resource
  common_tags = merge(var.extra_tags, {
    Project     = "Velociraptor"
    Environment = var.environment
    ManagedBy   = "Terraform"
  })
}

################################################################################
# Module: resource_group
# Owns: random suffix, Azure Resource Group
################################################################################

module "resource_group" {
  source = "./modules/resource_group"

  prefix   = local.prefix
  location = var.location
  tags     = local.common_tags
}

################################################################################
# Module: networking
# Owns: VNet, Subnet, NSGs (server + client), Public IPs, NICs, NSG associations
################################################################################

module "networking" {
  source = "./modules/networking"

  prefix              = local.prefix
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  tags                = local.common_tags

  vnet_cidr   = var.vnet_cidr
  subnet_cidr = var.subnet_cidr

  admin_source_ip  = var.admin_source_ip
  client_source_ip = var.client_source_ip

  velociraptor_frontend_port = var.velociraptor_frontend_port
  velociraptor_gui_port      = var.velociraptor_gui_port

  load_balancer_enabled                      = var.load_balancer_enabled
  application_gateway_enabled                = var.application_gateway_enabled
  application_gateway_subnet_cidr            = var.application_gateway_subnet_cidr
  application_gateway_certificate_name       = var.application_gateway_certificate_name
  application_gateway_certificate_pfx_base64 = var.application_gateway_certificate_pfx_base64
  application_gateway_certificate_password   = var.application_gateway_certificate_password
}

################################################################################
# Module: linux_vm
# Owns: Ubuntu 22.04 VM (Velociraptor server) + cloud-init bootstrap
################################################################################

module "linux_vm" {
  source = "./modules/linux_vm"

  prefix              = local.prefix
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  tags                = local.common_tags

  # NIC comes from the networking module
  nic_id = module.networking.server_nic_id

  vm_size             = var.server_vm_size
  os_disk_size_gb     = var.server_disk_size_gb
  admin_username      = var.linux_admin_username
  ssh_public_key_path = var.ssh_public_key_path
}

################################################################################
# Module: management_vm
# Owns: Small Ubuntu VM used as the internal Ansible controller (no public IP)
################################################################################

module "management_vm" {
  source = "./modules/linux_vm"

  prefix              = local.prefix
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  tags                = local.common_tags

  # NIC comes from the networking module
  nic_id = module.networking.management_nic_id

  vm_size             = var.management_vm_size
  os_disk_size_gb     = var.management_disk_size_gb
  admin_username      = var.linux_admin_username
  ssh_public_key_path = var.ssh_public_key_path
}

################################################################################
# Module: windows_vm
# Owns: Windows Server 2022 VM (Velociraptor client) + WinRM bootstrap extension
################################################################################

module "windows_vm" {
  source = "./modules/windows_vm"

  prefix              = local.prefix
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name
  tags                = local.common_tags

  # NIC comes from the networking module
  nic_id = module.networking.client_nic_id

  vm_size         = var.client_vm_size
  os_disk_size_gb = var.client_disk_size_gb
  admin_username  = var.windows_admin_username
  admin_password  = var.windows_admin_password
}

################################################################################
# Module: dns
# Owns: Azure DNS Zone A records for server and client (optional, for production)
# Skipped if var.dns_zone_name is empty.
################################################################################

module "dns" {
  count  = var.dns_zone_name != "" ? 1 : 0
  source = "./modules/dns"

  dns_zone_name                = var.dns_zone_name
  dns_zone_resource_group_name = var.dns_zone_resource_group_name != "" ? var.dns_zone_resource_group_name : module.resource_group.name
  server_public_ip             = var.application_gateway_enabled ? module.networking.server_agw_public_ip : (var.load_balancer_enabled ? module.networking.server_lb_public_ip : module.networking.server_public_ip)
  client_public_ip             = module.networking.client_public_ip
  server_dns_name              = var.server_dns_name
  client_dns_name              = var.client_dns_name
  create_client_dns_record     = var.create_client_dns_record
  tags                         = local.common_tags
}

################################################################################
# Ansible Inventory — written to disk after every apply
#
# The inventory.tftpl template is rendered using outputs from the networking
# module (public IPs) and the VM modules (usernames), then written as
# ansible/inventory.ini — ready for immediate use.
################################################################################

resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0600"

  content = templatefile("${path.module}/templates/inventory.tftpl", {
    server_public_ip          = module.networking.server_public_ip
    server_private_ip         = module.networking.server_private_ip
    client_public_ip          = module.networking.client_public_ip
    server_fqdn               = var.dns_zone_name != "" ? module.dns[0].server_fqdn : null
    client_fqdn               = var.dns_zone_name != "" && var.create_client_dns_record ? module.dns[0].client_fqdn : null
    linux_admin_username      = module.linux_vm.admin_username
    management_admin_username = module.management_vm.admin_username
    management_private_ip     = module.networking.management_private_ip
    ssh_private_key_path      = var.ssh_private_key_path
    windows_admin_username    = module.windows_vm.admin_username
    windows_admin_password    = var.windows_admin_password
  })

  depends_on = [
    module.linux_vm,
    module.management_vm,
    module.windows_vm,
  ]
}
