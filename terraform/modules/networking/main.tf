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
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "*"
    description                = "SSH allowed only from inside the VNet (management VM / Bastion)"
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

  security_rule {
    name                       = "Allow-LoadBalancer-Probe-GUI"
    priority                   = 125
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = tostring(var.velociraptor_gui_port)
    source_address_prefix      = "168.63.129.16"
    destination_address_prefix = "*"
    description                = "Allow Azure Load Balancer health probes for Velociraptor GUI"
  }

  security_rule {
    name                       = "Allow-LoadBalancer-Probe-Frontend"
    priority                   = 126
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = tostring(var.velociraptor_frontend_port)
    source_address_prefix      = "168.63.129.16"
    destination_address_prefix = "*"
    description                = "Allow Azure Load Balancer health probes for Velociraptor frontend"
  }
  security_rule {
    name                       = "Allow-AppGateway-Backend-GUI"
    priority                   = 127
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = tostring(var.velociraptor_gui_port)
    source_address_prefix      = var.application_gateway_subnet_cidr
    destination_address_prefix = "*"
    description                = "Allow Application Gateway backend traffic to Velociraptor GUI"
  }
  security_rule {
    name                       = "Allow-AppGateway-Backend-Frontend"
    priority                   = 128
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = tostring(var.velociraptor_frontend_port)
    source_address_prefix      = var.application_gateway_subnet_cidr
    destination_address_prefix = "*"
    description                = "Allow Application Gateway backend traffic to Velociraptor frontend"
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

resource "azurerm_public_ip" "server_lb" {
  count               = var.load_balancer_enabled ? 1 : 0
  name                = "pip-${var.prefix}-lb"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_public_ip" "server_agw" {
  count               = var.application_gateway_enabled ? 1 : 0
  name                = "pip-${var.prefix}-agw"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_subnet" "application_gateway" {
  count                = var.application_gateway_enabled ? 1 : 0
  name                 = "snet-${var.prefix}-agw"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.application_gateway_subnet_cidr]
}

resource "azurerm_application_gateway" "server" {
  count               = var.application_gateway_enabled ? 1 : 0
  name                = "agw-${var.prefix}-server"
  location            = var.location
  resource_group_name = var.resource_group_name

  sku {
    name     = "Standard_v2"
    tier     = "Standard_v2"
    capacity = 2
  }

  gateway_ip_configuration {
    name      = "appgw-gateway-ip-config"
    subnet_id = azurerm_subnet.application_gateway[0].id
  }

  frontend_port {
    name = "frontend-port-443"
    port = 443
  }

  frontend_port {
    name = "frontend-port-8000"
    port = var.velociraptor_frontend_port
  }

  frontend_ip_configuration {
    name                 = "appgw-front-end"
    public_ip_address_id = azurerm_public_ip.server_agw[0].id
  }

  ssl_certificate {
    name     = var.application_gateway_certificate_name
    data     = var.application_gateway_certificate_pfx_base64
    password = var.application_gateway_certificate_password
  }

  backend_address_pool {
    name         = "backendpool-${var.prefix}-server"
    ip_addresses = [azurerm_network_interface.server.private_ip_address]
  }

  backend_http_settings {
    name                  = "http-settings-gui"
    cookie_based_affinity = "Disabled"
    port                  = var.velociraptor_gui_port
    protocol              = "Http"
    request_timeout       = 30
    probe_name            = "probe-gui"
  }

  backend_http_settings {
    name                  = "http-settings-frontend"
    cookie_based_affinity = "Disabled"
    port                  = var.velociraptor_frontend_port
    protocol              = "Http"
    request_timeout       = 30
    probe_name            = "probe-frontend"
  }

  probe {
    name                = "probe-gui"
    protocol            = "Tcp"
    port                = var.velociraptor_gui_port
    host                = "127.0.0.1"
    path                = "/"
    interval            = 30
    timeout             = 30
    unhealthy_threshold = 3
  }

  probe {
    name                = "probe-frontend"
    protocol            = "Tcp"
    port                = var.velociraptor_frontend_port
    host                = "127.0.0.1"
    path                = "/"
    interval            = 30
    timeout             = 30
    unhealthy_threshold = 3
  }

  http_listener {
    name                           = "listener-gui"
    frontend_ip_configuration_name = "appgw-front-end"
    frontend_port_name             = "frontend-port-443"
    protocol                       = "Https"
    ssl_certificate_name           = var.application_gateway_certificate_name
  }

  http_listener {
    name                           = "listener-frontend"
    frontend_ip_configuration_name = "appgw-front-end"
    frontend_port_name             = "frontend-port-8000"
    protocol                       = "Http"
  }

  request_routing_rule {
    name                       = "rule-gui"
    rule_type                  = "Basic"
    http_listener_name         = "listener-gui"
    backend_address_pool_name  = "backendpool-${var.prefix}-server"
    backend_http_settings_name = "http-settings-gui"
  }

  request_routing_rule {
    name                       = "rule-frontend"
    rule_type                  = "Basic"
    http_listener_name         = "listener-frontend"
    backend_address_pool_name  = "backendpool-${var.prefix}-server"
    backend_http_settings_name = "http-settings-frontend"
  }

  tags = var.tags
}

resource "azurerm_lb" "server" {
  count               = var.load_balancer_enabled ? 1 : 0
  name                = "lb-${var.prefix}-server"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"
  frontend_ip_configuration {
    name                 = "lb-front-end"
    public_ip_address_id = azurerm_public_ip.server_lb[0].id
  }
  tags = var.tags
}

resource "azurerm_lb_backend_address_pool" "server" {
  count           = var.load_balancer_enabled ? 1 : 0
  name            = "bepool-${var.prefix}-server"
  loadbalancer_id = azurerm_lb.server[0].id
}

resource "azurerm_lb_probe" "gui" {
  count           = var.load_balancer_enabled ? 1 : 0
  name            = "probe-${var.prefix}-gui"
  loadbalancer_id = azurerm_lb.server[0].id
  protocol        = "Tcp"
  port            = var.velociraptor_gui_port
}

resource "azurerm_lb_probe" "frontend" {
  count           = var.load_balancer_enabled ? 1 : 0
  name            = "probe-${var.prefix}-frontend"
  loadbalancer_id = azurerm_lb.server[0].id
  protocol        = "Tcp"
  port            = var.velociraptor_frontend_port
}

resource "azurerm_lb_rule" "gui" {
  count                          = var.load_balancer_enabled ? 1 : 0
  name                           = "rule-${var.prefix}-gui"
  loadbalancer_id                = azurerm_lb.server[0].id
  protocol                       = "Tcp"
  frontend_port                  = var.velociraptor_gui_port
  backend_port                   = var.velociraptor_gui_port
  frontend_ip_configuration_name = azurerm_lb.server[0].frontend_ip_configuration[0].name
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.server[0].id]
  probe_id                       = azurerm_lb_probe.gui[0].id
}

resource "azurerm_lb_rule" "frontend" {
  count                          = var.load_balancer_enabled ? 1 : 0
  name                           = "rule-${var.prefix}-frontend"
  loadbalancer_id                = azurerm_lb.server[0].id
  protocol                       = "Tcp"
  frontend_port                  = var.velociraptor_frontend_port
  backend_port                   = var.velociraptor_frontend_port
  frontend_ip_configuration_name = azurerm_lb.server[0].frontend_ip_configuration[0].name
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.server[0].id]
  probe_id                       = azurerm_lb_probe.frontend[0].id
}

resource "azurerm_network_interface_backend_address_pool_association" "server" {
  count                   = var.load_balancer_enabled ? 1 : 0
  network_interface_id    = azurerm_network_interface.server.id
  ip_configuration_name   = "ipconfig-server"
  backend_address_pool_id = azurerm_lb_backend_address_pool.server[0].id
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
resource "azurerm_network_interface" "management" {
  name                = "nic-${var.prefix}-mgmt"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig-management"
    subnet_id                     = azurerm_subnet.this.id
    private_ip_address_allocation = "Dynamic"
    # No public IP — access via Bastion or from within VNet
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

resource "azurerm_network_interface_security_group_association" "management" {
  network_interface_id      = azurerm_network_interface.management.id
  network_security_group_id = azurerm_network_security_group.server.id
}
