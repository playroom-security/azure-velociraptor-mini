################################################################################
# Module: resource_group
#
# Responsibilities:
#   - Generate a short random suffix to keep resource names globally unique
#   - Create the Azure Resource Group that every other module deploys into
################################################################################

terraform {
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
}

# Six-character lowercase alphanum suffix — avoids name collisions on re-deploy
resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${var.prefix}-${random_string.suffix.result}"
  location = var.location
  tags     = var.tags
}
