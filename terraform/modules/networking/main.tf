################################################################################
# Module: networking
#
# Responsibilities:
#   - Virtual Network + Subnet
#   - Network Security Group for the Linux server
#       Inbound: SSH (22), Velociraptor Frontend (8000), Admin GUI (8889)
#   - Network Security Group for the Windows client
#       Inbound: WinRM HTTPS (5986), RDP (3389)
#   - Public IP addresses (Static / Standard SKU) for both VMs
#   - Network Interface Cards for both VMs
#   - NSG-to-NIC associations
################################################################################

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }
}

# ── Virtual Network ───────────────────────────────────────────────────────────

resource "azurerm_virtual_network" "this" {
  name                = "vnet-${var.prefix}"
  address_space       = [var.vnet_cidr]
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_subnet" "this" {
  name                 = "snet-${var.prefix}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.subnet_cidr]
}

# ── Network Security Group: Linux Server ─────────────────────────────────────

resource "azurerm_network_security_group" "server" {
  name                = "nsg-${var.prefix}-server"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  security_rule {
    name                       = "Allow-SSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.admin_source_ip
    destination_address_prefix = "*"
    description                = "SSH for admin access and Ansible configuration"
  }

  security_rule {
    name                       = "Allow-Velociraptor-Frontend"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = tostring(var.velociraptor_frontend_port)
    source_address_prefix      = var.client_source_ip
    destination_address_prefix = "*"
    description                = "Velociraptor client-to-server communications"
  }

  security_rule {
    name                       = "Allow-Velociraptor-GUI"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = tostring(var.velociraptor_gui_port)
    source_address_prefix      = var.admin_source_ip
    destination_address_prefix = "*"
    description                = "Velociraptor Admin GUI (HTTPS, self-signed)"
  }
}

# ── Network Security Group: Windows Client ────────────────────────────────────

resource "azurerm_network_security_group" "client" {
  name                = "nsg-${var.prefix}-client"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  security_rule {
    name                       = "Allow-WinRM-HTTPS"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5986"
    source_address_prefix      = var.admin_source_ip
    destination_address_prefix = "*"
    description                = "WinRM over HTTPS — required for Ansible"
  }

  security_rule {
    name                       = "Allow-RDP"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = var.admin_source_ip
    destination_address_prefix = "*"
    description                = "RDP for admin access — restrict or remove in production"
  }
}

# ── Public IP Addresses ───────────────────────────────────────────────────────

resource "azurerm_public_ip" "server" {
  name                = "pip-${var.prefix}-server"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_public_ip" "client" {
  name                = "pip-${var.prefix}-client"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

# ── Network Interface Cards ───────────────────────────────────────────────────

resource "azurerm_network_interface" "server" {
  name                = "nic-${var.prefix}-server"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig-server"
    subnet_id                     = azurerm_subnet.this.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.server.id
  }
}

resource "azurerm_network_interface" "client" {
  name                = "nic-${var.prefix}-client"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig-client"
    subnet_id                     = azurerm_subnet.this.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.client.id
  }
}

# ── NSG → NIC Associations ────────────────────────────────────────────────────

resource "azurerm_network_interface_security_group_association" "server" {
  network_interface_id      = azurerm_network_interface.server.id
  network_security_group_id = azurerm_network_security_group.server.id
}

resource "azurerm_network_interface_security_group_association" "client" {
  network_interface_id      = azurerm_network_interface.client.id
  network_security_group_id = azurerm_network_security_group.client.id
}
