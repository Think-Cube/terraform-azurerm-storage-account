mock_provider "azurerm" {
  mock_resource "azurerm_storage_account" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-weu/providers/Microsoft.Storage/storageAccounts/sttestweu"
    }
  }
}

variables {
  name                = "sttestweu"
  resource_group_name = "rg-test-weu"
  location            = "westeurope"
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_storage_account.this.account_replication_type == "ZRS" && azurerm_storage_account.this.account_kind == "StorageV2" && azurerm_storage_account.this.min_tls_version == "TLS1_2"
    error_message = "The account must default to zone-redundant StorageV2 with TLS 1.2."
  }

  assert {
    condition     = !azurerm_storage_account.this.shared_access_key_enabled && !azurerm_storage_account.this.public_network_access_enabled && !azurerm_storage_account.this.allow_nested_items_to_be_public && !azurerm_storage_account.this.local_user_enabled
    error_message = "Keys, public network access, public containers and local users must be off by default."
  }

  assert {
    condition     = azurerm_storage_account.this.network_rules[0].default_action == "Deny" && contains(azurerm_storage_account.this.network_rules[0].bypass, "AzureServices")
    error_message = "The network rules must deny by default and let trusted Azure services through."
  }

  assert {
    condition     = azurerm_storage_account.this.blob_properties[0].delete_retention_policy[0].days == 7 && azurerm_storage_account.this.blob_properties[0].container_delete_retention_policy[0].days == 7
    error_message = "Blobs and containers must be kept for 7 days after deletion by default."
  }

  assert {
    condition = (
      length(azurerm_storage_account_customer_managed_key.this) + length(azurerm_storage_account_static_website.this) + length(azurerm_storage_container.this) +
      length(azurerm_storage_share.this) + length(azurerm_storage_queue.this) + length(azurerm_storage_table.this) + length(azurerm_storage_management_policy.this) +
      length(azurerm_private_endpoint.this) + length(azurerm_monitor_diagnostic_setting.this) + length(azurerm_management_lock.this)
    ) == 0
    error_message = "Nothing but the account may be created by default."
  }
}

run "data_services" {
  command = plan

  variables {
    allow_nested_items_to_be_public = true
    encryption_scopes = {
      tenanta = {}
    }
    containers = {
      uploads = { default_encryption_scope = "tenanta" }
      public  = { access_type = "blob" }
      audit   = { immutability_policy = { period_in_days = 365, protected_append_writes_enabled = true } }
    }
    shares = {
      profiles = {
        quota       = 100
        access_tier = "Hot"
        acls        = [{ id = "read-only", access_policies = [{ permissions = "rl" }] }]
      }
    }
    queues         = { orders = {} }
    tables         = { sessions = {} }
    static_website = { error_404_document = "404.html" }
    queue_properties = {
      logging = { retention_policy_days = 7 }
    }
  }

  assert {
    condition     = azurerm_storage_container.this["uploads"].default_encryption_scope == "tenanta" && azurerm_storage_container.this["public"].container_access_type == "blob"
    error_message = "Container settings must be applied."
  }

  assert {
    condition     = length(azurerm_storage_container_immutability_policy.this) == 1 && azurerm_storage_container_immutability_policy.this["audit"].immutability_period_in_days == 365
    error_message = "Only the container with an immutability policy gets one."
  }

  assert {
    condition     = azurerm_storage_share.this["profiles"].quota == 100 && azurerm_storage_share.this["profiles"].enabled_protocol == "SMB"
    error_message = "The share must use the given quota over SMB."
  }

  assert {
    condition     = azurerm_storage_queue.this["orders"].name == "orders" && azurerm_storage_table.this["sessions"].name == "sessions"
    error_message = "Queues and tables must be named after their keys."
  }

  assert {
    condition     = azurerm_storage_account_static_website.this[0].index_document == "index.html" && azurerm_storage_account_queue_properties.this[0].logging[0].version == "1.0"
    error_message = "The static website and queue logging must use their defaults."
  }
}

run "data_lake_and_sftp" {
  command = plan

  variables {
    is_hns_enabled     = true
    sftp_enabled       = true
    local_user_enabled = true
    data_lake_filesystems = {
      raw = { aces = [{ type = "user", permissions = "rwx" }, { type = "group", id = "00000000-0000-0000-0000-000000000001", permissions = "r-x" }, { type = "mask", permissions = "r-x" }] }
    }
    containers = { exchange = {} }
    local_users = {
      partner = {
        ssh_authorized_keys = [{ key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAs2KjnIFcKmWaZ1HyFDSUquNMpzRCTDpCkRL/WUL7ai partner-test-key" }]
        permission_scopes   = [{ service = "blob", resource_name = "exchange", read = true, write = true, list = true }]
      }
    }
  }

  assert {
    condition     = azurerm_storage_account.this.is_hns_enabled && azurerm_storage_account.this.sftp_enabled
    error_message = "The account must have a hierarchical namespace and SFTP."
  }

  assert {
    condition     = length(azurerm_storage_data_lake_gen2_filesystem.this["raw"].ace) == 3 && alltrue([for ace in azurerm_storage_data_lake_gen2_filesystem.this["raw"].ace : ace.scope == "access"]) && azurerm_storage_account_local_user.this["partner"].permission_scope[0].permissions[0].write && azurerm_storage_account_local_user.this["partner"].ssh_key_enabled
    error_message = "Filesystem ACLs and local user permissions must be applied."
  }
}

run "lifecycle_inventory_replication_and_protection" {
  command = plan

  variables {
    managed_identities = { system_assigned = true }
    blob_properties = {
      versioning_enabled    = true
      change_feed_enabled   = true
      restore_days          = 6
      delete_retention_days = 7
    }
    customer_managed_key = { key_vault_key_id = "https://kv-test.vault.azure.net/keys/storage-cmk" }
    containers           = { logs = {}, inventory = {} }
    management_policy_rules = {
      archive-logs = {
        prefix_match = ["logs/"]
        base_blob    = { tier_to_cool_after_days_since_modification_greater_than = 30, delete_after_days_since_modification_greater_than = 365 }
        version      = { delete_after_days_since_creation = 90 }
      }
    }
    blob_inventory_rules = {
      weekly = { storage_container_name = "inventory", schema_fields = ["Name", "Content-Length"], filter = { blob_types = ["blockBlob"] } }
    }
    object_replications = {
      dr = {
        destination_storage_account_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-dr/providers/Microsoft.Storage/storageAccounts/stdr"
        rules                          = [{ source_container_name = "logs", destination_container_name = "logs" }]
      }
    }
    defender   = {}
    sas_policy = { expiration_period = "1.00:00:00", expiration_action = "Block" }
  }

  assert {
    condition     = azurerm_storage_account.this.identity[0].type == "SystemAssigned" && azurerm_storage_account_customer_managed_key.this[0].user_assigned_identity_id == null
    error_message = "A customer-managed key must be read with the system-assigned identity when no other is given."
  }

  assert {
    condition     = azurerm_storage_account.this.blob_properties[0].restore_policy[0].days == 6
    error_message = "Point-in-time restore must be applied."
  }

  assert {
    condition     = azurerm_storage_management_policy.this[0].rule[0].name == "archive-logs" && azurerm_storage_management_policy.this[0].rule[0].actions[0].base_blob[0].delete_after_days_since_modification_greater_than == 365
    error_message = "The lifecycle rule must be applied."
  }

  assert {
    condition     = one(azurerm_storage_blob_inventory_policy.this[0].rules[*].format) == "Parquet" && length(azurerm_storage_object_replication.this) == 1
    error_message = "The inventory and object replication must be created."
  }

  assert {
    condition     = azurerm_security_center_storage_defender.this[0].malware_scanning_on_upload_enabled && azurerm_storage_account.this.sas_policy[0].expiration_action == "Block"
    error_message = "Defender and the SAS policy must be applied."
  }
}

run "private_endpoints_diagnostics_and_lock" {
  command = apply

  variables {
    private_endpoints = {
      blob = {
        subresource_name              = "blob"
        subnet_resource_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-net/providers/Microsoft.Network/virtualNetworks/vnet/subnets/snet-pep"
        private_dns_zone_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-dns/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net"]
      }
      file = {
        subresource_name   = "file"
        subnet_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-net/providers/Microsoft.Network/virtualNetworks/vnet/subnets/snet-pep"
        ip_configurations  = { static = { private_ip_address = "10.0.1.20" } }
      }
    }
    diagnostic_settings = {
      account = { workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-mon/providers/Microsoft.OperationalInsights/workspaces/log-test" }
      blob    = { target = "blob", workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-mon/providers/Microsoft.OperationalInsights/workspaces/log-test", log_categories = ["StorageWrite", "StorageDelete"] }
    }
    lock = { kind = "CanNotDelete" }
  }

  assert {
    condition     = azurerm_private_endpoint.this["blob"].private_service_connection[0].subresource_names == tolist(["blob"]) && azurerm_private_endpoint.this["file"].ip_configuration[0].member_name == "file"
    error_message = "Each private endpoint must connect to its own service."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this["account"].target_resource_id == azurerm_storage_account.this.id && length(azurerm_monitor_diagnostic_setting.this["account"].enabled_log) == 0
    error_message = "The account setting must target the account with metrics only."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this["blob"].target_resource_id == "${azurerm_storage_account.this.id}/blobServices/default" && length(azurerm_monitor_diagnostic_setting.this["blob"].enabled_log) == 2
    error_message = "The blob setting must target the blob service with the given logs."
  }

  assert {
    condition     = azurerm_management_lock.this[0].lock_level == "CanNotDelete"
    error_message = "The lock must be applied."
  }
}

run "rejects_invalid_name" {
  command = plan

  variables {
    name = "St-Test"
  }

  expect_failures = [var.name]
}

run "rejects_sftp_without_hierarchical_namespace" {
  command = plan

  variables {
    sftp_enabled       = true
    local_user_enabled = true
  }

  expect_failures = [var.sftp_enabled]
}

run "rejects_restore_without_versioning" {
  command = plan

  variables {
    blob_properties = { restore_days = 5 }
  }

  expect_failures = [var.blob_properties]
}

run "rejects_public_container_without_permission" {
  command = plan

  variables {
    containers = { public = { access_type = "container" } }
  }

  expect_failures = [var.containers]
}

run "rejects_customer_managed_key_without_identity" {
  command = plan

  variables {
    customer_managed_key = { key_vault_key_id = "https://kv-test.vault.azure.net/keys/storage-cmk" }
  }

  expect_failures = [var.customer_managed_key]
}

run "rejects_invalid_private_endpoint_subresource" {
  command = plan

  variables {
    private_endpoints = { sql = { subresource_name = "sqlServer", subnet_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-net/providers/Microsoft.Network/virtualNetworks/vnet/subnets/snet" } }
  }

  expect_failures = [var.private_endpoints]
}

run "rejects_invalid_diagnostic_target" {
  command = plan

  variables {
    diagnostic_settings = { web = { target = "web", workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-mon/providers/Microsoft.OperationalInsights/workspaces/log-test" } }
  }

  expect_failures = [var.diagnostic_settings]
}

run "rejects_share_quota_out_of_range" {
  command = plan

  variables {
    shares = { huge = { quota = 200000 } }
  }

  expect_failures = [var.shares]
}

run "rejects_lifecycle_rule_without_action" {
  command = plan

  variables {
    management_policy_rules = { nothing = {} }
  }

  expect_failures = [var.management_policy_rules]
}

run "rejects_key_vault_scope_without_key" {
  command = plan

  variables {
    encryption_scopes = { tenanta = { source = "Microsoft.KeyVault" } }
  }

  expect_failures = [var.encryption_scopes]
}

run "rejects_invalid_encryption_scope_name" {
  command = plan

  variables {
    encryption_scopes = { tenant-a = {} }
  }

  expect_failures = [var.encryption_scopes]
}

# A premium block blob account plans without an access tier, which Azure
# would reject for this kind.
run "soft_delete_off_and_premium_block_blobs" {
  command = plan

  variables {
    account_kind             = "BlockBlobStorage"
    account_tier             = "Premium"
    account_replication_type = "LRS"
    blob_properties          = { delete_retention_days = 0, container_delete_retention_days = 0 }
    share_properties         = { retention_days = 0 }
  }

  assert {
    condition     = length(azurerm_storage_account.this.blob_properties[0].delete_retention_policy) == 0 && length(azurerm_storage_account.this.blob_properties[0].container_delete_retention_policy) == 0 && length(azurerm_storage_account.this.share_properties[0].retention_policy) == 0
    error_message = "A retention of 0 days must turn soft delete off."
  }
}

run "password_only_local_user_and_short_container_name" {
  command = plan

  variables {
    is_hns_enabled     = true
    local_user_enabled = true
    containers         = { a-b = {} }
    local_users = {
      partner = {
        ssh_password_enabled = true
        permission_scopes    = [{ service = "blob", resource_name = "a-b", read = true }]
      }
    }
  }

  assert {
    condition     = !azurerm_storage_account_local_user.this["partner"].ssh_key_enabled && azurerm_storage_account_local_user.this["partner"].ssh_password_enabled
    error_message = "A user without keys must have key sign-in off and a password."
  }

  assert {
    condition     = azurerm_storage_container.this["a-b"].name == "a-b"
    error_message = "A three-character name with a hyphen must be accepted."
  }
}

run "rejects_archive_on_zone_redundant_account" {
  command = plan

  variables {
    management_policy_rules = {
      archive = { base_blob = { tier_to_archive_after_days_since_modification_greater_than = 90 } }
    }
  }

  expect_failures = [var.management_policy_rules]
}

run "rejects_access_tier_on_block_blob_account" {
  command = plan

  variables {
    account_kind = "BlockBlobStorage"
    account_tier = "Premium"
    access_tier  = "Hot"
  }

  expect_failures = [var.access_tier]
}

run "rejects_zone_redundant_blob_storage_account" {
  command = plan

  variables {
    account_kind = "BlobStorage"
  }

  expect_failures = [var.account_replication_type]
}

run "rejects_tls_1_3" {
  command = plan

  variables {
    min_tls_version = "TLS1_3"
  }

  expect_failures = [var.min_tls_version]
}

run "rejects_too_long_container_name" {
  command = plan

  variables {
    containers = { long = { name = "a-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" } }
  }

  expect_failures = [var.containers]
}

run "rejects_local_user_without_sign_in" {
  command = plan

  variables {
    is_hns_enabled     = true
    local_user_enabled = true
    local_users        = { nobody = {} }
  }

  expect_failures = [var.local_users]
}
