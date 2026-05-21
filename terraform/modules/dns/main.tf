################################################################################
# DNS Zone Module — Azure DNS for Velociraptor Server & Clients
#
# Creates or imports an existing Azure DNS Zone and registers:
#   - A record for the Velociraptor server (public IP)
#   - Optional A record for clients (internal or public discovery)
#
# Note: The DNS zone itself may exist in a shared/central resource group.
# Set var.dns_zone_resource_group_name to reference it.
################################################################################

# Import an existing DNS zone or create a new one
data "azurerm_dns_zone" "main" {
  name                = var.dns_zone_name
  resource_group_name = var.dns_zone_resource_group_name
}

# A Record for Velociraptor Server (public IP)
resource "azurerm_dns_a_record" "server" {
  name                = var.server_dns_name
  zone_name           = data.azurerm_dns_zone.main.name
  resource_group_name = data.azurerm_dns_zone.main.resource_group_name
  ttl                 = var.dns_ttl
  records             = [var.server_public_ip]

  tags = var.tags
}

# A Record for Velociraptor Client (optional, useful for internal discovery)
resource "azurerm_dns_a_record" "client" {
  count = var.create_client_dns_record ? 1 : 0

  name                = var.client_dns_name
  zone_name           = data.azurerm_dns_zone.main.name
  resource_group_name = data.azurerm_dns_zone.main.resource_group_name
  ttl                 = var.dns_ttl
  records             = [var.client_public_ip]

  tags = var.tags
}
