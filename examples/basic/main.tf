terraform {
  required_version = ">= 1.14"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

# Account keys are off, so Terraform reaches the data plane with Microsoft Entra ID.
provider "azurerm" {
  features {}
  storage_use_azuread = true
}

data "azurerm_client_config" "current" {}

module "resource_group" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-resource-group.git?ref=v1.0.1"

  name     = "rg-app-dev-weu"
  location = var.location
}

# A small project without a private network: the public endpoint is on, but
# only the listed addresses get through.
module "storage_account" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-azurerm-storage-account.git?ref=v1.0.0"
  source = "../.."

  name                     = var.name
  resource_group_name      = module.resource_group.name
  location                 = var.location
  account_replication_type = "LRS"

  public_network_access_enabled = true
  network_rules = {
    ip_rules = var.allowed_ip_ranges
  }

  containers = {
    uploads = {}
  }

  role_assignments = {
    deployer = {
      role_definition_id_or_name = "Storage Blob Data Contributor"
      principal_id               = data.azurerm_client_config.current.object_id
    }
  }
}
