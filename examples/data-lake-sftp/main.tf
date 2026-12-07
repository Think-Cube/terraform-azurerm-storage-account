terraform {
  required_version = ">= 1.14"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

provider "azurerm" {
  features {}
  storage_use_azuread = true
}

module "resource_group" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-resource-group.git?ref=v1.0.1"

  name     = "rg-lake-weu"
  location = var.location
}

# A Data Lake Storage Gen2 account with a filesystem per zone, POSIX ACLs for
# an analytics group, and an SFTP drop for a partner that signs in with an SSH key.
module "storage_account" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-azurerm-storage-account.git?ref=v1.0.0"
  source = "../.."

  name                = var.name
  resource_group_name = module.resource_group.name
  location            = var.location

  is_hns_enabled     = true
  sftp_enabled       = true
  local_user_enabled = true

  public_network_access_enabled = true
  network_rules = {
    ip_rules = var.partner_ip_ranges
  }

  data_lake_filesystems = {
    raw = {
      aces = [{ type = "group", id = var.analytics_group_object_id, permissions = "r-x" }]
    }
    curated = {
      aces = [{ type = "group", id = var.analytics_group_object_id, permissions = "rwx" }]
    }
  }

  containers = {
    partner-drop = {}
  }

  local_users = {
    partner = {
      home_directory      = "partner-drop"
      ssh_authorized_keys = [{ key = var.partner_ssh_public_key, description = "Partner upload key" }]
      permission_scopes = [{
        service       = "blob"
        resource_name = "partner-drop"
        create        = true
        write         = true
        list          = true
      }]
    }
  }
}
