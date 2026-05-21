################################################################################
# Bootstrap — Terraform Remote State Backend
#
# Run this ONCE before initializing the main Terraform configuration.
# It provisions the Azure Storage Account that holds remote Terraform state.
#
# This module uses local state intentionally — it only manages a handful of
# durable resources (RG + Storage Account) that rarely change.
#
# Usage:
#   cd terraform/bootstrap
#   terraform init
#   terraform apply
#   terraform output -raw backend_conf > ../backend.conf
#   cd ..
#   terraform init -backend-config=backend.conf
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
}

provider "azurerm" {
  features {}
}

locals {
  # Sanitize project_name for use in storage account name (lowercase alphanumeric, max 8 chars)
  safe_name = substr(replace(lower(var.project_name), "-", ""), 0, 8)
}

resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_resource_group" "tfstate" {
  name     = "rg-tfstate-${var.project_name}-${random_string.suffix.result}"
  location = var.location
  tags     = var.tags
}

resource "azurerm_storage_account" "tfstate" {
  # Name must be globally unique, 3-24 chars, lowercase alphanumeric only.
  # Pattern: st<project>tfstate<suffix> — max 24 chars with 8-char project cap.
  name                     = "st${local.safe_name}tfstate${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.tfstate.name
  location                 = azurerm_resource_group.tfstate.location
  account_tier             = "Standard"
  account_replication_type = "GRS"
  min_tls_version          = "TLS1_2"

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 30
    }
  }

  tags = var.tags

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_name  = azurerm_storage_account.tfstate.name
  container_access_type = "private"
}
