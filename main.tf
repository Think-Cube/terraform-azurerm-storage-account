locals {
  identity_type = join(", ", compact([
    var.managed_identities.system_assigned ? "SystemAssigned" : "",
    length(var.managed_identities.user_assigned_resource_ids) > 0 ? "UserAssigned" : "",
  ]))

  # Diagnostic settings target the account or one of its services.
  diagnostic_targets = {
    account = azurerm_storage_account.this.id
    blob    = "${azurerm_storage_account.this.id}/blobServices/default"
    file    = "${azurerm_storage_account.this.id}/fileServices/default"
    queue   = "${azurerm_storage_account.this.id}/queueServices/default"
    table   = "${azurerm_storage_account.this.id}/tableServices/default"
  }
}

# prevent_destroy cannot depend on a variable, so it would stop every caller
# from removing an account. Soft delete, versioning, immutability and the
# optional lock protect the data instead.
# tflint-ignore: azurerm_resources_missing_prevent_destroy
resource "azurerm_storage_account" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  account_kind                      = var.account_kind
  account_tier                      = var.account_tier
  account_replication_type          = var.account_replication_type
  access_tier                       = var.access_tier
  provisioned_billing_model_version = var.provisioned_billing_model_version
  edge_zone                         = var.edge_zone
  dns_endpoint_type                 = var.dns_endpoint_type

  https_traffic_only_enabled        = var.https_traffic_only_enabled
  min_tls_version                   = var.min_tls_version
  shared_access_key_enabled         = var.shared_access_key_enabled
  default_to_oauth_authentication   = var.default_to_oauth_authentication
  allow_nested_items_to_be_public   = var.allow_nested_items_to_be_public
  public_network_access_enabled     = var.public_network_access_enabled
  cross_tenant_replication_enabled  = var.cross_tenant_replication_enabled
  allowed_copy_scope                = var.allowed_copy_scope
  infrastructure_encryption_enabled = var.infrastructure_encryption_enabled
  queue_encryption_key_type         = var.queue_encryption_key_type
  table_encryption_key_type         = var.table_encryption_key_type

  is_hns_enabled           = var.is_hns_enabled
  nfsv3_enabled            = var.nfsv3_enabled
  sftp_enabled             = var.sftp_enabled
  local_user_enabled       = var.local_user_enabled
  large_file_share_enabled = var.large_file_share_enabled

  dynamic "identity" {
    for_each = local.identity_type == "" ? [] : [local.identity_type]

    content {
      type         = identity.value
      identity_ids = length(var.managed_identities.user_assigned_resource_ids) > 0 ? var.managed_identities.user_assigned_resource_ids : null
    }
  }

  network_rules {
    default_action             = var.network_rules.default_action
    bypass                     = var.network_rules.bypass
    ip_rules                   = var.network_rules.ip_rules
    virtual_network_subnet_ids = var.network_rules.virtual_network_subnet_ids

    dynamic "private_link_access" {
      for_each = var.network_rules.private_link_access

      content {
        endpoint_resource_id = private_link_access.value.endpoint_resource_id
        endpoint_tenant_id   = private_link_access.value.endpoint_tenant_id
      }
    }
  }

  dynamic "blob_properties" {
    for_each = var.blob_properties == null ? [] : [var.blob_properties]

    content {
      versioning_enabled            = blob_properties.value.versioning_enabled
      change_feed_enabled           = blob_properties.value.change_feed_enabled
      change_feed_retention_in_days = blob_properties.value.change_feed_retention_in_days
      default_service_version       = blob_properties.value.default_service_version
      last_access_time_enabled      = blob_properties.value.last_access_time_enabled

      dynamic "delete_retention_policy" {
        for_each = blob_properties.value.delete_retention_days == 0 ? [] : [blob_properties.value]

        content {
          days                     = delete_retention_policy.value.delete_retention_days
          permanent_delete_enabled = delete_retention_policy.value.permanent_delete_enabled
        }
      }

      dynamic "container_delete_retention_policy" {
        for_each = blob_properties.value.container_delete_retention_days == 0 ? [] : [blob_properties.value.container_delete_retention_days]

        content {
          days = container_delete_retention_policy.value
        }
      }

      dynamic "restore_policy" {
        for_each = blob_properties.value.restore_days == null ? [] : [blob_properties.value.restore_days]

        content {
          days = restore_policy.value
        }
      }

      dynamic "cors_rule" {
        for_each = blob_properties.value.cors_rules

        content {
          allowed_headers    = cors_rule.value.allowed_headers
          allowed_methods    = cors_rule.value.allowed_methods
          allowed_origins    = cors_rule.value.allowed_origins
          exposed_headers    = cors_rule.value.exposed_headers
          max_age_in_seconds = cors_rule.value.max_age_in_seconds
        }
      }
    }
  }

  dynamic "share_properties" {
    for_each = var.share_properties == null ? [] : [var.share_properties]

    content {
      dynamic "retention_policy" {
        for_each = share_properties.value.retention_days == 0 ? [] : [share_properties.value.retention_days]

        content {
          days = retention_policy.value
        }
      }

      dynamic "smb" {
        for_each = share_properties.value.smb == null ? [] : [share_properties.value.smb]

        content {
          versions                        = smb.value.versions
          authentication_types            = smb.value.authentication_types
          kerberos_ticket_encryption_type = smb.value.kerberos_ticket_encryption_type
          channel_encryption_type         = smb.value.channel_encryption_type
          multichannel_enabled            = smb.value.multichannel_enabled
        }
      }

      dynamic "cors_rule" {
        for_each = share_properties.value.cors_rules

        content {
          allowed_headers    = cors_rule.value.allowed_headers
          allowed_methods    = cors_rule.value.allowed_methods
          allowed_origins    = cors_rule.value.allowed_origins
          exposed_headers    = cors_rule.value.exposed_headers
          max_age_in_seconds = cors_rule.value.max_age_in_seconds
        }
      }
    }
  }

  dynamic "azure_files_authentication" {
    for_each = var.azure_files_authentication == null ? [] : [var.azure_files_authentication]

    content {
      directory_type                 = azure_files_authentication.value.directory_type
      default_share_level_permission = azure_files_authentication.value.default_share_level_permission

      dynamic "active_directory" {
        for_each = azure_files_authentication.value.active_directory == null ? [] : [azure_files_authentication.value.active_directory]

        content {
          domain_name         = active_directory.value.domain_name
          domain_guid         = active_directory.value.domain_guid
          domain_sid          = active_directory.value.domain_sid
          forest_name         = active_directory.value.forest_name
          netbios_domain_name = active_directory.value.netbios_domain_name
          storage_sid         = active_directory.value.storage_sid
        }
      }
    }
  }

  dynamic "custom_domain" {
    for_each = var.custom_domain == null ? [] : [var.custom_domain]

    content {
      name          = custom_domain.value.name
      use_subdomain = custom_domain.value.use_subdomain
    }
  }

  dynamic "immutability_policy" {
    for_each = var.immutability_policy == null ? [] : [var.immutability_policy]

    content {
      state                         = immutability_policy.value.state
      period_since_creation_in_days = immutability_policy.value.period_since_creation_in_days
      allow_protected_append_writes = immutability_policy.value.allow_protected_append_writes
    }
  }

  dynamic "routing" {
    for_each = var.routing == null ? [] : [var.routing]

    content {
      choice                      = routing.value.choice
      publish_internet_endpoints  = routing.value.publish_internet_endpoints
      publish_microsoft_endpoints = routing.value.publish_microsoft_endpoints
    }
  }

  dynamic "sas_policy" {
    for_each = var.sas_policy == null ? [] : [var.sas_policy]

    content {
      expiration_period = sas_policy.value.expiration_period
      expiration_action = sas_policy.value.expiration_action
    }
  }

  # Customer-managed keys are set by azurerm_storage_account_customer_managed_key,
  # which also supports system-assigned identities.
  lifecycle {
    ignore_changes = [customer_managed_key]
  }
}

resource "azurerm_storage_account_customer_managed_key" "this" {
  count = var.customer_managed_key == null ? 0 : 1

  storage_account_id           = azurerm_storage_account.this.id
  key_vault_key_id             = var.customer_managed_key.key_vault_key_id
  user_assigned_identity_id    = var.customer_managed_key.user_assigned_identity_id
  federated_identity_client_id = var.customer_managed_key.federated_identity_client_id
}

resource "azurerm_storage_account_static_website" "this" {
  count = var.static_website == null ? 0 : 1

  storage_account_id = azurerm_storage_account.this.id
  index_document     = var.static_website.index_document
  error_404_document = var.static_website.error_404_document

  # Data-plane calls need the private endpoints and data roles; a $web container
  # managed in containers must exist before Azure would create its own.
  depends_on = [
    azurerm_private_endpoint.this,
    azurerm_role_assignment.this,
    azurerm_storage_container.this,
  ]
}

resource "azurerm_storage_account_queue_properties" "this" {
  count = var.queue_properties == null ? 0 : 1

  storage_account_id = azurerm_storage_account.this.id

  depends_on = [azurerm_private_endpoint.this, azurerm_role_assignment.this]

  dynamic "logging" {
    for_each = var.queue_properties.logging == null ? [] : [var.queue_properties.logging]

    content {
      version               = logging.value.version
      delete                = logging.value.delete
      read                  = logging.value.read
      write                 = logging.value.write
      retention_policy_days = logging.value.retention_policy_days
    }
  }

  dynamic "hour_metrics" {
    for_each = var.queue_properties.hour_metrics == null ? [] : [var.queue_properties.hour_metrics]

    content {
      version               = hour_metrics.value.version
      include_apis          = hour_metrics.value.include_apis
      retention_policy_days = hour_metrics.value.retention_policy_days
    }
  }

  dynamic "minute_metrics" {
    for_each = var.queue_properties.minute_metrics == null ? [] : [var.queue_properties.minute_metrics]

    content {
      version               = minute_metrics.value.version
      include_apis          = minute_metrics.value.include_apis
      retention_policy_days = minute_metrics.value.retention_policy_days
    }
  }

  dynamic "cors_rule" {
    for_each = var.queue_properties.cors_rules

    content {
      allowed_headers    = cors_rule.value.allowed_headers
      allowed_methods    = cors_rule.value.allowed_methods
      allowed_origins    = cors_rule.value.allowed_origins
      exposed_headers    = cors_rule.value.exposed_headers
      max_age_in_seconds = cors_rule.value.max_age_in_seconds
    }
  }
}

resource "azurerm_storage_account_table_properties" "this" {
  count = var.table_properties == null ? 0 : 1

  storage_account_id = azurerm_storage_account.this.id

  depends_on = [azurerm_private_endpoint.this, azurerm_role_assignment.this]

  dynamic "logging" {
    for_each = var.table_properties.logging == null ? [] : [var.table_properties.logging]

    content {
      version               = logging.value.version
      delete                = logging.value.delete
      read                  = logging.value.read
      write                 = logging.value.write
      retention_policy_days = logging.value.retention_policy_days
    }
  }

  dynamic "hour_metrics" {
    for_each = var.table_properties.hour_metrics == null ? [] : [var.table_properties.hour_metrics]

    content {
      version               = hour_metrics.value.version
      include_apis          = hour_metrics.value.include_apis
      retention_policy_days = hour_metrics.value.retention_policy_days
    }
  }

  dynamic "minute_metrics" {
    for_each = var.table_properties.minute_metrics == null ? [] : [var.table_properties.minute_metrics]

    content {
      version               = minute_metrics.value.version
      include_apis          = minute_metrics.value.include_apis
      retention_policy_days = minute_metrics.value.retention_policy_days
    }
  }

  dynamic "cors_rule" {
    for_each = var.table_properties.cors_rules

    content {
      allowed_headers    = cors_rule.value.allowed_headers
      allowed_methods    = cors_rule.value.allowed_methods
      allowed_origins    = cors_rule.value.allowed_origins
      exposed_headers    = cors_rule.value.exposed_headers
      max_age_in_seconds = cors_rule.value.max_age_in_seconds
    }
  }
}

resource "azurerm_storage_encryption_scope" "this" {
  for_each = var.encryption_scopes

  name                               = coalesce(each.value.name, each.key)
  storage_account_id                 = azurerm_storage_account.this.id
  source                             = each.value.source
  key_vault_key_id                   = each.value.key_vault_key_id
  infrastructure_encryption_required = each.value.infrastructure_encryption_required
}

resource "azurerm_storage_container" "this" {
  for_each = var.containers

  name                              = coalesce(each.value.name, each.key)
  storage_account_id                = azurerm_storage_account.this.id
  container_access_type             = each.value.access_type
  default_encryption_scope          = each.value.default_encryption_scope
  encryption_scope_override_enabled = each.value.encryption_scope_override_enabled
  metadata                          = each.value.metadata

  depends_on = [azurerm_storage_encryption_scope.this]
}

resource "azurerm_storage_container_immutability_policy" "this" {
  for_each = { for key, container in var.containers : key => container.immutability_policy if container.immutability_policy != null }

  storage_container_resource_manager_id = azurerm_storage_container.this[each.key].id
  immutability_period_in_days           = each.value.period_in_days
  protected_append_writes_enabled       = each.value.protected_append_writes_enabled
  protected_append_writes_all_enabled   = each.value.protected_append_writes_all_enabled
  locked                                = each.value.locked
}

resource "azurerm_storage_data_lake_gen2_filesystem" "this" {
  for_each = var.data_lake_filesystems

  name                     = coalesce(each.value.name, each.key)
  storage_account_id       = azurerm_storage_account.this.id
  owner                    = each.value.owner
  group                    = each.value.group
  default_encryption_scope = each.value.default_encryption_scope
  properties               = each.value.properties

  dynamic "ace" {
    for_each = each.value.aces

    content {
      type        = ace.value.type
      permissions = ace.value.permissions
      id          = ace.value.id
      scope       = ace.value.scope
    }
  }

  # The filesystem API is a data-plane call: it needs the private endpoints and
  # the data roles granted in the same run.
  depends_on = [
    azurerm_storage_encryption_scope.this,
    azurerm_private_endpoint.this,
    azurerm_role_assignment.this,
  ]
}

resource "azurerm_storage_share" "this" {
  for_each = var.shares

  name               = coalesce(each.value.name, each.key)
  storage_account_id = azurerm_storage_account.this.id
  quota              = each.value.quota
  access_tier        = each.value.access_tier
  enabled_protocol   = each.value.enabled_protocol
  metadata           = each.value.metadata

  dynamic "acl" {
    for_each = each.value.acls

    content {
      id = acl.value.id

      dynamic "access_policy" {
        for_each = acl.value.access_policies

        content {
          permissions = access_policy.value.permissions
          start       = access_policy.value.start
          expiry      = access_policy.value.expiry
        }
      }
    }
  }
}

resource "azurerm_storage_queue" "this" {
  for_each = var.queues

  name               = coalesce(each.value.name, each.key)
  storage_account_id = azurerm_storage_account.this.id
  metadata           = each.value.metadata
}

resource "azurerm_storage_table" "this" {
  for_each = var.tables

  name               = coalesce(each.value.name, each.key)
  storage_account_id = azurerm_storage_account.this.id

  dynamic "acl" {
    for_each = each.value.acls

    content {
      id = acl.value.id

      dynamic "access_policy" {
        for_each = acl.value.access_policies

        content {
          permissions = access_policy.value.permissions
          start       = access_policy.value.start
          expiry      = access_policy.value.expiry
        }
      }
    }
  }
}

resource "azurerm_storage_account_local_user" "this" {
  for_each = var.local_users

  name                 = coalesce(each.value.name, each.key)
  storage_account_id   = azurerm_storage_account.this.id
  home_directory       = each.value.home_directory
  ssh_key_enabled      = coalesce(each.value.ssh_key_enabled, length(each.value.ssh_authorized_keys) > 0)
  ssh_password_enabled = each.value.ssh_password_enabled

  dynamic "ssh_authorized_key" {
    for_each = each.value.ssh_authorized_keys

    content {
      key         = ssh_authorized_key.value.key
      description = ssh_authorized_key.value.description
    }
  }

  dynamic "permission_scope" {
    for_each = each.value.permission_scopes

    content {
      service       = permission_scope.value.service
      resource_name = permission_scope.value.resource_name

      permissions {
        create = permission_scope.value.create
        delete = permission_scope.value.delete
        list   = permission_scope.value.list
        read   = permission_scope.value.read
        write  = permission_scope.value.write
      }
    }
  }

  depends_on = [azurerm_storage_container.this, azurerm_storage_share.this]
}

resource "azurerm_storage_management_policy" "this" {
  count = length(var.management_policy_rules) > 0 ? 1 : 0

  storage_account_id = azurerm_storage_account.this.id

  dynamic "rule" {
    for_each = var.management_policy_rules

    content {
      name    = rule.key
      enabled = rule.value.enabled

      filters {
        blob_types   = rule.value.blob_types
        prefix_match = rule.value.prefix_match

        dynamic "match_blob_index_tag" {
          for_each = rule.value.match_blob_index_tags

          content {
            name      = match_blob_index_tag.value.name
            operation = match_blob_index_tag.value.operation
            value     = match_blob_index_tag.value.value
          }
        }
      }

      actions {
        dynamic "base_blob" {
          for_each = rule.value.base_blob == null ? [] : [rule.value.base_blob]

          content {
            auto_tier_to_hot_from_cool_enabled                             = base_blob.value.auto_tier_to_hot_from_cool_enabled
            tier_to_cool_after_days_since_modification_greater_than        = base_blob.value.tier_to_cool_after_days_since_modification_greater_than
            tier_to_cool_after_days_since_last_access_time_greater_than    = base_blob.value.tier_to_cool_after_days_since_last_access_time_greater_than
            tier_to_cool_after_days_since_creation_greater_than            = base_blob.value.tier_to_cool_after_days_since_creation_greater_than
            tier_to_cold_after_days_since_modification_greater_than        = base_blob.value.tier_to_cold_after_days_since_modification_greater_than
            tier_to_cold_after_days_since_last_access_time_greater_than    = base_blob.value.tier_to_cold_after_days_since_last_access_time_greater_than
            tier_to_cold_after_days_since_creation_greater_than            = base_blob.value.tier_to_cold_after_days_since_creation_greater_than
            tier_to_archive_after_days_since_modification_greater_than     = base_blob.value.tier_to_archive_after_days_since_modification_greater_than
            tier_to_archive_after_days_since_last_access_time_greater_than = base_blob.value.tier_to_archive_after_days_since_last_access_time_greater_than
            tier_to_archive_after_days_since_creation_greater_than         = base_blob.value.tier_to_archive_after_days_since_creation_greater_than
            tier_to_archive_after_days_since_last_tier_change_greater_than = base_blob.value.tier_to_archive_after_days_since_last_tier_change_greater_than
            delete_after_days_since_modification_greater_than              = base_blob.value.delete_after_days_since_modification_greater_than
            delete_after_days_since_last_access_time_greater_than          = base_blob.value.delete_after_days_since_last_access_time_greater_than
            delete_after_days_since_creation_greater_than                  = base_blob.value.delete_after_days_since_creation_greater_than
          }
        }

        dynamic "snapshot" {
          for_each = rule.value.snapshot == null ? [] : [rule.value.snapshot]

          content {
            change_tier_to_cool_after_days_since_creation                  = snapshot.value.change_tier_to_cool_after_days_since_creation
            tier_to_cold_after_days_since_creation_greater_than            = snapshot.value.tier_to_cold_after_days_since_creation_greater_than
            change_tier_to_archive_after_days_since_creation               = snapshot.value.change_tier_to_archive_after_days_since_creation
            tier_to_archive_after_days_since_last_tier_change_greater_than = snapshot.value.tier_to_archive_after_days_since_last_tier_change_greater_than
            delete_after_days_since_creation_greater_than                  = snapshot.value.delete_after_days_since_creation_greater_than
          }
        }

        dynamic "version" {
          for_each = rule.value.version == null ? [] : [rule.value.version]

          content {
            change_tier_to_cool_after_days_since_creation                  = version.value.change_tier_to_cool_after_days_since_creation
            tier_to_cold_after_days_since_creation_greater_than            = version.value.tier_to_cold_after_days_since_creation_greater_than
            change_tier_to_archive_after_days_since_creation               = version.value.change_tier_to_archive_after_days_since_creation
            tier_to_archive_after_days_since_last_tier_change_greater_than = version.value.tier_to_archive_after_days_since_last_tier_change_greater_than
            delete_after_days_since_creation                               = version.value.delete_after_days_since_creation
          }
        }
      }
    }
  }
}

resource "azurerm_storage_blob_inventory_policy" "this" {
  count = length(var.blob_inventory_rules) > 0 ? 1 : 0

  storage_account_id = azurerm_storage_account.this.id

  dynamic "rules" {
    for_each = var.blob_inventory_rules

    content {
      name                   = rules.key
      storage_container_name = rules.value.storage_container_name
      format                 = rules.value.format
      schedule               = rules.value.schedule
      scope                  = rules.value.scope
      schema_fields          = rules.value.schema_fields

      dynamic "filter" {
        for_each = rules.value.filter == null ? [] : [rules.value.filter]

        content {
          blob_types            = filter.value.blob_types
          prefix_match          = filter.value.prefix_match
          exclude_prefixes      = filter.value.exclude_prefixes
          include_blob_versions = filter.value.include_blob_versions
          include_deleted       = filter.value.include_deleted
          include_snapshots     = filter.value.include_snapshots
        }
      }
    }
  }

  depends_on = [azurerm_storage_container.this]
}

resource "azurerm_storage_object_replication" "this" {
  for_each = var.object_replications

  source_storage_account_id      = azurerm_storage_account.this.id
  destination_storage_account_id = each.value.destination_storage_account_id
  metrics_enabled                = each.value.metrics_enabled

  dynamic "rules" {
    for_each = each.value.rules

    content {
      source_container_name        = rules.value.source_container_name
      destination_container_name   = rules.value.destination_container_name
      copy_blobs_created_after     = rules.value.copy_blobs_created_after
      filter_out_blobs_with_prefix = rules.value.filter_out_blobs_with_prefix
    }
  }

  depends_on = [azurerm_storage_container.this]
}

resource "azurerm_security_center_storage_defender" "this" {
  count = var.defender == null ? 0 : 1

  storage_account_id                          = azurerm_storage_account.this.id
  override_subscription_settings_enabled      = var.defender.override_subscription_settings_enabled
  malware_scanning_on_upload_enabled          = var.defender.malware_scanning_on_upload_enabled
  malware_scanning_on_upload_cap_gb_per_month = var.defender.malware_scanning_on_upload_cap_gb_per_month
  sensitive_data_discovery_enabled            = var.defender.sensitive_data_discovery_enabled
  scan_results_event_grid_topic_id            = var.defender.scan_results_event_grid_topic_id
}

resource "azurerm_private_endpoint" "this" {
  for_each = var.private_endpoints

  name                          = coalesce(each.value.name, "pep-${var.name}-${each.key}")
  resource_group_name           = coalesce(each.value.resource_group_name, var.resource_group_name)
  location                      = coalesce(each.value.location, var.location)
  subnet_id                     = each.value.subnet_resource_id
  custom_network_interface_name = each.value.network_interface_name
  edge_zone                     = each.value.edge_zone
  tags                          = coalesce(each.value.tags, var.tags)

  private_service_connection {
    name                           = coalesce(each.value.private_service_connection_name, "psc-${var.name}-${each.key}")
    private_connection_resource_id = azurerm_storage_account.this.id
    subresource_names              = [each.value.subresource_name]
    is_manual_connection           = each.value.is_manual_connection
    request_message                = each.value.is_manual_connection ? each.value.request_message : null
  }

  dynamic "private_dns_zone_group" {
    for_each = length(each.value.private_dns_zone_resource_ids) > 0 ? [each.value] : []

    content {
      name                 = private_dns_zone_group.value.private_dns_zone_group_name
      private_dns_zone_ids = private_dns_zone_group.value.private_dns_zone_resource_ids
    }
  }

  dynamic "ip_configuration" {
    for_each = each.value.ip_configurations

    content {
      name               = coalesce(ip_configuration.value.name, ip_configuration.key)
      private_ip_address = ip_configuration.value.private_ip_address
      subresource_name   = each.value.subresource_name
      member_name        = each.value.subresource_name
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = var.diagnostic_settings

  name                           = coalesce(each.value.name, "diag-${each.key}")
  target_resource_id             = local.diagnostic_targets[each.value.target]
  log_analytics_workspace_id     = each.value.workspace_resource_id
  log_analytics_destination_type = each.value.log_analytics_destination_type
  storage_account_id             = each.value.storage_account_resource_id
  eventhub_authorization_rule_id = each.value.event_hub_authorization_rule_resource_id
  eventhub_name                  = each.value.event_hub_name
  partner_solution_id            = each.value.partner_solution_resource_id

  # The account itself only has metrics; its services also have logs.
  dynamic "enabled_log" {
    for_each = each.value.target == "account" ? [] : each.value.log_categories

    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_log" {
    for_each = each.value.target == "account" || length(each.value.log_categories) > 0 ? [] : each.value.log_groups

    content {
      category_group = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = each.value.metric_categories

    content {
      category = enabled_metric.value
    }
  }
}

resource "azurerm_role_assignment" "this" {
  for_each = var.role_assignments

  scope                                  = azurerm_storage_account.this.id
  principal_id                           = each.value.principal_id
  principal_type                         = each.value.principal_type
  role_definition_id                     = startswith(each.value.role_definition_id_or_name, "/") ? each.value.role_definition_id_or_name : null
  role_definition_name                   = startswith(each.value.role_definition_id_or_name, "/") ? null : each.value.role_definition_id_or_name
  description                            = each.value.description
  condition                              = each.value.condition
  condition_version                      = each.value.condition_version
  skip_service_principal_aad_check       = each.value.skip_service_principal_aad_check
  delegated_managed_identity_resource_id = each.value.delegated_managed_identity_resource_id
}

resource "azurerm_management_lock" "this" {
  count = var.lock == null ? 0 : 1

  name       = coalesce(var.lock.name, "lock-${var.lock.kind}")
  scope      = azurerm_storage_account.this.id
  lock_level = var.lock.kind
  notes      = var.lock.notes

  # A ReadOnly lock blocks writes to everything under the account, so create
  # the lock last and remove it first.
  depends_on = [
    azurerm_storage_account_customer_managed_key.this,
    azurerm_storage_account_static_website.this,
    azurerm_storage_account_queue_properties.this,
    azurerm_storage_account_table_properties.this,
    azurerm_storage_encryption_scope.this,
    azurerm_storage_container.this,
    azurerm_storage_container_immutability_policy.this,
    azurerm_storage_data_lake_gen2_filesystem.this,
    azurerm_storage_share.this,
    azurerm_storage_queue.this,
    azurerm_storage_table.this,
    azurerm_storage_account_local_user.this,
    azurerm_storage_management_policy.this,
    azurerm_storage_blob_inventory_policy.this,
    azurerm_storage_object_replication.this,
    azurerm_security_center_storage_defender.this,
    azurerm_private_endpoint.this,
    azurerm_monitor_diagnostic_setting.this,
    azurerm_role_assignment.this,
  ]
}
