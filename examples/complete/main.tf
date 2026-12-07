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

data "azurerm_client_config" "current" {}

module "resource_group" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-resource-group.git?ref=v1.0.1"

  name     = "rg-data-prod-weu"
  location = var.location
}

module "log_analytics_workspace" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-log-analytics-workspace.git?ref=v1.1.0"

  name                = "log-data-prod-weu"
  resource_group_name = module.resource_group.name
  location            = var.location
}

module "storage_identity" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-user-assigned-identity.git?ref=v1.0.0"

  name                = "id-storage-prod-weu"
  resource_group_name = module.resource_group.name
  location            = var.location
}

module "key_vault" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-key-vault.git?ref=v1.1.0"

  name                = var.key_vault_name
  resource_group_name = module.resource_group.name
  location            = var.location

  role_assignments = {
    deployer = {
      role_definition_id_or_name = "Key Vault Crypto Officer"
      principal_id               = data.azurerm_client_config.current.object_id
    }
    storage = {
      role_definition_id_or_name = "Key Vault Crypto Service Encryption User"
      principal_id               = module.storage_identity.principal_id
      principal_type             = "ServicePrincipal"
    }
  }

  keys = {
    storage-cmk = {
      key_size        = 3072
      key_opts        = ["wrapKey", "unwrapKey"]
      rotation_policy = { expire_after = "P1Y", notify_before_expiry = "P30D", automatic = { time_before_expiry = "P60D" } }
    }
  }
}

resource "azurerm_virtual_network" "this" {
  name                = "vnet-data-prod-weu"
  resource_group_name = module.resource_group.name
  location            = var.location
  address_space       = ["10.30.0.0/16"]
}

resource "azurerm_subnet" "private_endpoints" {
  name                 = "snet-private-endpoints"
  resource_group_name  = module.resource_group.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = ["10.30.1.0/24"]
}

resource "azurerm_private_dns_zone" "this" {
  for_each = toset(["blob", "file"])

  name                = "privatelink.${each.key}.core.windows.net"
  resource_group_name = module.resource_group.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each = azurerm_private_dns_zone.this

  name                = "vnet-data-prod-weu"
  private_dns_zone_id = each.value.id
  virtual_network_id  = azurerm_virtual_network.this.id
}

# A production account reached only through private endpoints and encrypted
# with a rotating customer-managed key, with versioning and point-in-time
# restore, lifecycle rules, an immutable audit container, Defender malware
# scanning, logs of every write and delete, and a lock.
module "storage_account" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-azurerm-storage-account.git?ref=v1.0.0"
  source = "../.."

  name                     = var.name
  resource_group_name      = module.resource_group.name
  location                 = var.location
  account_replication_type = "GZRS"

  managed_identities   = { user_assigned_resource_ids = [module.storage_identity.id] }
  customer_managed_key = { key_vault_key_id = module.key_vault.key_ids["storage-cmk"], user_assigned_identity_id = module.storage_identity.id }

  blob_properties = {
    versioning_enabled            = true
    change_feed_enabled           = true
    change_feed_retention_in_days = 30
    restore_days                  = 13
    delete_retention_policy       = { days = 14 }
    last_access_time_enabled      = true
  }

  containers = {
    documents = {}
    audit = {
      immutability_policy = { period_in_days = 2555, protected_append_writes_enabled = true }
    }
  }

  management_policy_rules = {
    cool-and-archive-documents = {
      prefix_match = ["documents/"]
      base_blob = {
        tier_to_cool_after_days_since_last_access_time_greater_than = 30
        tier_to_archive_after_days_since_modification_greater_than  = 180
      }
      version = { delete_after_days_since_creation = 90 }
    }
  }

  private_endpoints = {
    blob = {
      subresource_name              = "blob"
      subnet_resource_id            = azurerm_subnet.private_endpoints.id
      private_dns_zone_resource_ids = [azurerm_private_dns_zone.this["blob"].id]
    }
    file = {
      subresource_name              = "file"
      subnet_resource_id            = azurerm_subnet.private_endpoints.id
      private_dns_zone_resource_ids = [azurerm_private_dns_zone.this["file"].id]
    }
  }

  defender = {
    malware_scanning_on_upload_cap_gb_per_month = 1000
  }

  diagnostic_settings = {
    account = { workspace_resource_id = module.log_analytics_workspace.id }
    blob = {
      target                = "blob"
      workspace_resource_id = module.log_analytics_workspace.id
      log_categories        = ["StorageWrite", "StorageDelete"]
    }
  }

  role_assignments = {
    deployer = {
      role_definition_id_or_name = "Storage Blob Data Owner"
      principal_id               = data.azurerm_client_config.current.object_id
    }
  }

  lock = {
    kind  = "CanNotDelete"
    notes = "Production documents and audit records."
  }

  tags = {
    environment = "production"
  }
}
