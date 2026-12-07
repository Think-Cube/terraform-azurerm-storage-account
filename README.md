# terraform-azurerm-storage-account

[![CI](https://github.com/Think-Cube/terraform-azurerm-storage-account/actions/workflows/module.yml/badge.svg)](https://github.com/Think-Cube/terraform-azurerm-storage-account/actions/workflows/module.yml)
[![Release](https://img.shields.io/github/v/release/Think-Cube/terraform-azurerm-storage-account)](https://github.com/Think-Cube/terraform-azurerm-storage-account/releases)
[![License](https://img.shields.io/github/license/Think-Cube/terraform-azurerm-storage-account)](LICENSE)

Terraform module for an Azure Storage account with every account setting, and with containers, Data Lake filesystems, file shares, queues, tables, static website, encryption scopes, customer-managed keys, SFTP local users, lifecycle management, blob inventory, object replication, Defender for Storage, private endpoints, diagnostic settings, a management lock and role assignments.

## Usage

```hcl
provider "azurerm" {
  features {}
  storage_use_azuread = true
}

module "storage_account" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-storage-account.git?ref=v1.0.0"

  name                = "stappprodweu"
  resource_group_name = "rg-app-prod-weu"
  location            = "westeurope"

  containers = {
    documents = {}
  }

  private_endpoints = {
    blob = {
      subresource_name              = "blob"
      subnet_resource_id            = azurerm_subnet.private_endpoints.id
      private_dns_zone_resource_ids = [azurerm_private_dns_zone.blob.id]
    }
  }

  role_assignments = {
    app = {
      role_definition_id_or_name = "Storage Blob Data Contributor"
      principal_id               = module.app_identity.principal_id
      principal_type             = "ServicePrincipal"
    }
  }
}
```

Pin `ref` to a release tag. Dependabot's `terraform` ecosystem proposes new releases of modules sourced this way.

The module does not configure the `azurerm` provider; configure it in your root module.

### Defaults

- **Microsoft Entra ID only.** Account keys and SAS tokens signed with them are off (`shared_access_key_enabled = false`), so set `storage_use_azuread = true` in the provider and grant data roles such as `Storage Blob Data Contributor` through `role_assignments`. Services that still need keys, such as Azure Functions on a consumption plan, turn them back on.
- **No public access.** The public endpoints are off and the network rules deny everything except trusted Azure services. Reach the account through `private_endpoints`, one per service, or turn `public_network_access_enabled` on and list your addresses in `network_rules.ip_rules`. Containers cannot be public unless `allow_nested_items_to_be_public` allows it.
- **Recoverable data.** Deleted blobs and containers are kept for 7 days; set `delete_retention_days` or `container_delete_retention_days` in `blob_properties` to `0` to turn this off. TLS 1.2, HTTPS only and zone-redundant storage (`ZRS`) are the defaults.
- Local users, SFTP and NFS are off until you turn them on.

Containers, shares, queues, tables, local users and policies are managed through Azure Resource Manager, so they need no network access to the account. Data Lake filesystems, the static website and the queue and table service settings call the account itself: for those, Terraform must run from a network that reaches the private endpoints, or from an address in `network_rules`, and hold a data role such as `Storage Blob Data Owner`. A new role can take a few minutes to apply; if the first apply fails with `403`, run it again.

### Data protection

`blob_properties` turns on versioning, the change feed and point-in-time restore. `immutability_policy` and the `immutability_policy` of a container keep blobs unchangeable for a period; once locked, a policy can never be removed. `customer_managed_key` encrypts the account with a Key Vault key, read with a user-assigned or the system-assigned identity; use a versionless key ID so the account follows rotations. `encryption_scopes` let containers use their own keys. `object_replications` copy blobs to another account, and `defender` scans uploads for malware.

### Costs and housekeeping

`management_policy_rules` move blobs to cooler tiers or delete them after a number of days since modification, last access or creation, and clean up snapshots and old versions. `blob_inventory_rules` write weekly or daily reports of the account's contents to a container.

### Data Lake and SFTP

With `is_hns_enabled`, the account becomes a Data Lake Storage Gen2 account: `data_lake_filesystems` set owners and POSIX ACLs, and `sftp_enabled` with `local_users` lets partners exchange files with an SSH key or a generated password.

### Logs

Storage keeps metrics on the account and logs on each service, so `diagnostic_settings` takes a `target`: `account` for metrics, or `blob`, `file`, `queue` or `table` for logs such as `StorageWrite` and `StorageDelete`.

The module manages the account and its configuration, not the data in it: blobs, files, directories and table entities are left to applications. Storage Mover, Azure File Sync and Azure Backup are separate services with their own modules.

More in [examples](examples):

- [basic](examples/basic): an account for a small project, reached over the public endpoint from listed addresses.
- [complete](examples/complete): a production account behind private endpoints with a customer-managed key, versioning and point-in-time restore, lifecycle rules, an immutable container, Defender and logs.
- [data-lake-sftp](examples/data-lake-sftp): a Data Lake account with POSIX ACLs and an SFTP drop for a partner.

## Development

The module is tested with `terraform test` against a mocked `azurerm` provider, so no Azure subscription is needed:

```bash
terraform fmt -recursive
terraform init -backend=false
terraform test
terraform-docs .
```

Pull requests also run TFLint with the azurerm ruleset, a Trivy misconfiguration scan and the tests on the oldest and newest supported Terraform versions.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.14 |
| azurerm | >= 5.0, < 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azurerm | >= 5.0, < 6.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_management_lock.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/management_lock) | resource |
| [azurerm_monitor_diagnostic_setting.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_private_endpoint.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_endpoint) | resource |
| [azurerm_role_assignment.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_security_center_storage_defender.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/security_center_storage_defender) | resource |
| [azurerm_storage_account.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account) | resource |
| [azurerm_storage_account_customer_managed_key.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account_customer_managed_key) | resource |
| [azurerm_storage_account_local_user.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account_local_user) | resource |
| [azurerm_storage_account_queue_properties.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account_queue_properties) | resource |
| [azurerm_storage_account_static_website.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account_static_website) | resource |
| [azurerm_storage_account_table_properties.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account_table_properties) | resource |
| [azurerm_storage_blob_inventory_policy.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_blob_inventory_policy) | resource |
| [azurerm_storage_container.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_container) | resource |
| [azurerm_storage_container_immutability_policy.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_container_immutability_policy) | resource |
| [azurerm_storage_data_lake_gen2_filesystem.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_data_lake_gen2_filesystem) | resource |
| [azurerm_storage_encryption_scope.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_encryption_scope) | resource |
| [azurerm_storage_management_policy.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_management_policy) | resource |
| [azurerm_storage_object_replication.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_object_replication) | resource |
| [azurerm_storage_queue.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_queue) | resource |
| [azurerm_storage_share.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_share) | resource |
| [azurerm_storage_table.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_table) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | Azure region of the account, such as `westeurope`. | `string` | n/a | yes |
| name | Name of the storage account, globally unique. Changing it creates a new account. | `string` | n/a | yes |
| resource_group_name | Name of the resource group to create the account in. | `string` | n/a | yes |
| access_tier | Default access tier of blobs: `Hot`, `Cool`, `Cold`, or `Premium` for premium accounts. `null` (default) lets Azure choose, which is `Hot` where a tier applies; `BlockBlobStorage` and `Storage` accounts take no tier. | `string` | `null` | no |
| account_kind | `StorageV2` (default), `BlockBlobStorage` or `FileStorage` for premium block blobs or files, or the legacy `Storage` and `BlobStorage`. | `string` | `"StorageV2"` | no |
| account_replication_type | Redundancy: `ZRS` (default, three zones in the region), `LRS`, `GRS`, `RAGRS`, `GZRS` or `RAGZRS`. | `string` | `"ZRS"` | no |
| account_tier | `Standard` (default) or `Premium`. Changing it creates a new account. | `string` | `"Standard"` | no |
| allow_nested_items_to_be_public | Allow containers with anonymous read access. Needed for `containers` with an `access_type` other than `private`. | `bool` | `false` | no |
| allowed_copy_scope | Restrict copy operations to accounts in the same tenant (`AAD`) or with private links to the same network (`PrivateLink`); `null` allows any source. | `string` | `null` | no |
| azure_files_authentication | Identity-based authentication for SMB access to file shares:<br/>- `directory_type`: `AADKERB` (Microsoft Entra Kerberos), `AD` (on-premises Active Directory) or `AADDS` (Microsoft Entra Domain Services).<br/>- `default_share_level_permission`: `None` (default), `StorageFileDataSmbShareReader`, `StorageFileDataSmbShareContributor` or `StorageFileDataSmbShareElevatedContributor`.<br/>- `active_directory`: `domain_name` and `domain_guid`, plus `domain_sid`, `forest_name`, `netbios_domain_name` and `storage_sid` for `AD`. | <pre>object({<br/>    directory_type                 = string<br/>    default_share_level_permission = optional(string)<br/>    active_directory = optional(object({<br/>      domain_name         = string<br/>      domain_guid         = string<br/>      domain_sid          = optional(string)<br/>      forest_name         = optional(string)<br/>      netbios_domain_name = optional(string)<br/>      storage_sid         = optional(string)<br/>    }))<br/>  })</pre> | `null` | no |
| blob_inventory_rules | Blob inventory reports, keyed by rule name:<br/>- `storage_container_name`: container that receives the reports.<br/>- `format` (`Csv` or `Parquet`), `schedule` (`Daily` or `Weekly`), `scope` (`Blob` or `Container`) and `schema_fields` such as `Name` and `Content-Length`.<br/>- `filter`: `blob_types`, `prefix_match`, `exclude_prefixes`, `include_blob_versions`, `include_deleted`, `include_snapshots`. | <pre>map(object({<br/>    storage_container_name = string<br/>    schema_fields          = list(string)<br/>    format                 = optional(string, "Parquet")<br/>    schedule               = optional(string, "Weekly")<br/>    scope                  = optional(string, "Blob")<br/>    filter = optional(object({<br/>      blob_types            = set(string)<br/>      prefix_match          = optional(set(string))<br/>      exclude_prefixes      = optional(set(string))<br/>      include_blob_versions = optional(bool)<br/>      include_deleted       = optional(bool)<br/>      include_snapshots     = optional(bool)<br/>    }))<br/>  }))</pre> | `{}` | no |
| blob_properties | Blob service settings; `null` leaves the service at Azure's defaults. By default, deleted blobs and containers are kept for 7 days:<br/>- `delete_retention_days`: keep deleted blobs for 1-365 days (default 7), or `0` to turn blob soft delete off; `permanent_delete_enabled` allows deleting soft-deleted blobs before then.<br/>- `container_delete_retention_days`: 1-365 (default 7), or `0` to turn container soft delete off.<br/>- `versioning_enabled`, `change_feed_enabled` and `change_feed_retention_in_days` (1-146000).<br/>- `restore_days`: point-in-time restore window; needs versioning, the change feed and a longer delete retention.<br/>- `last_access_time_enabled`: track access for lifecycle rules based on it.<br/>- `default_service_version` and up to five `cors_rules`. | <pre>object({<br/>    delete_retention_days           = optional(number, 7)<br/>    permanent_delete_enabled        = optional(bool, false)<br/>    container_delete_retention_days = optional(number, 7)<br/>    versioning_enabled              = optional(bool, false)<br/>    change_feed_enabled             = optional(bool, false)<br/>    change_feed_retention_in_days   = optional(number)<br/>    restore_days                    = optional(number)<br/>    last_access_time_enabled        = optional(bool, false)<br/>    default_service_version         = optional(string)<br/>    cors_rules = optional(list(object({<br/>      allowed_headers    = list(string)<br/>      allowed_methods    = list(string)<br/>      allowed_origins    = list(string)<br/>      exposed_headers    = list(string)<br/>      max_age_in_seconds = number<br/>    })), [])<br/>  })</pre> | `{}` | no |
| containers | Blob containers, keyed by any name that stays stable:<br/>- `name`: 3-63 lowercase letters, digits and hyphens; defaults to the key.<br/>- `access_type`: `private` (default), `blob` or `container`; public access also needs `allow_nested_items_to_be_public`.<br/>- `default_encryption_scope` and `encryption_scope_override_enabled`, `metadata`.<br/>- `immutability_policy`: time-based retention with `period_in_days`, `protected_append_writes_enabled`, `protected_append_writes_all_enabled` and `locked`. A locked policy can never be removed. | <pre>map(object({<br/>    name                              = optional(string)<br/>    access_type                       = optional(string, "private")<br/>    default_encryption_scope          = optional(string)<br/>    encryption_scope_override_enabled = optional(bool)<br/>    metadata                          = optional(map(string))<br/>    immutability_policy = optional(object({<br/>      period_in_days                      = number<br/>      protected_append_writes_enabled     = optional(bool)<br/>      protected_append_writes_all_enabled = optional(bool)<br/>      locked                              = optional(bool, false)<br/>    }))<br/>  }))</pre> | `{}` | no |
| cross_tenant_replication_enabled | Allow object replication to accounts in other Microsoft Entra tenants. | `bool` | `false` | no |
| custom_domain | Custom domain for the blob endpoint: `name`, and `use_subdomain` to verify it through an `asverify` CNAME record. | <pre>object({<br/>    name          = string<br/>    use_subdomain = optional(bool)<br/>  })</pre> | `null` | no |
| customer_managed_key | Encrypt the account with a key from Key Vault instead of a Microsoft-managed key:<br/>- `key_vault_key_id`: versionless key ID, such as the `key_ids` output of the Think-Cube key-vault module, so the account follows key rotations.<br/>- `user_assigned_identity_id`: identity that reads the key; without it, the system-assigned identity is used.<br/>- `federated_identity_client_id`: client ID of a multi-tenant application, for a key in another tenant. | <pre>object({<br/>    key_vault_key_id             = string<br/>    user_assigned_identity_id    = optional(string)<br/>    federated_identity_client_id = optional(string)<br/>  })</pre> | `null` | no |
| data_lake_filesystems | Data Lake Storage Gen2 filesystems, keyed by any name that stays stable; need `is_hns_enabled`:<br/>- `name`: defaults to the key. `owner`, `group`, `default_encryption_scope` and `properties`.<br/>- `aces`: POSIX access control entries with `type` (`user`, `group`, `mask`, `other`), `permissions` such as `rwx`, optional `id` and `scope` (`access` or `default`). The list replaces the root ACL, so include the owning user, owning group and `other` entries (without `id`), and a `mask` when adding named users or groups. An empty list leaves the existing ACL unchanged; to remove an entry, keep a non-empty list without it. | <pre>map(object({<br/>    name                     = optional(string)<br/>    owner                    = optional(string)<br/>    group                    = optional(string)<br/>    default_encryption_scope = optional(string)<br/>    properties               = optional(map(string))<br/>    aces = optional(list(object({<br/>      type        = string<br/>      permissions = string<br/>      id          = optional(string)<br/>      scope       = optional(string, "access")<br/>    })), [])<br/>  }))</pre> | `{}` | no |
| default_to_oauth_authentication | Make the Azure portal use Microsoft Entra ID instead of account keys. | `bool` | `true` | no |
| defender | Microsoft Defender for Storage settings of this account:<br/>- `override_subscription_settings_enabled`: use these settings instead of the subscription's.<br/>- `malware_scanning_on_upload_enabled` and `malware_scanning_on_upload_cap_gb_per_month` (`-1` for no cap).<br/>- `sensitive_data_discovery_enabled` and `scan_results_event_grid_topic_id`. | <pre>object({<br/>    override_subscription_settings_enabled      = optional(bool, true)<br/>    malware_scanning_on_upload_enabled          = optional(bool, true)<br/>    malware_scanning_on_upload_cap_gb_per_month = optional(number)<br/>    sensitive_data_discovery_enabled            = optional(bool, true)<br/>    scan_results_event_grid_topic_id            = optional(string)<br/>  })</pre> | `null` | no |
| diagnostic_settings | Diagnostic settings, keyed by any name that stays stable:<br/>- `target`: `account` (metrics only), or the `blob`, `file`, `queue` or `table` service (logs and metrics). Use one setting per target.<br/>- `name`: setting name; defaults to `diag-<key>`.<br/>- `workspace_resource_id`, `storage_account_resource_id`, `event_hub_authorization_rule_resource_id`, `event_hub_name`, `partner_solution_resource_id`: destinations; set at least one.<br/>- `log_categories` such as `StorageRead`, `StorageWrite` and `StorageDelete`; when empty, `log_groups` (default `allLogs`).<br/>- `metric_categories`: defaults to `Transaction`; `Capacity` is also available.<br/>- `log_analytics_destination_type`: `Dedicated` or `AzureDiagnostics`. | <pre>map(object({<br/>    target                                   = optional(string, "account")<br/>    name                                     = optional(string)<br/>    workspace_resource_id                    = optional(string)<br/>    storage_account_resource_id              = optional(string)<br/>    event_hub_authorization_rule_resource_id = optional(string)<br/>    event_hub_name                           = optional(string)<br/>    partner_solution_resource_id             = optional(string)<br/>    log_categories                           = optional(set(string), [])<br/>    log_groups                               = optional(set(string), ["allLogs"])<br/>    metric_categories                        = optional(set(string), ["Transaction"])<br/>    log_analytics_destination_type           = optional(string)<br/>  }))</pre> | `{}` | no |
| dns_endpoint_type | `Standard` (default) or `AzureDnsZone` for accounts beyond the standard per-subscription limit. Changing it creates a new account. | `string` | `"Standard"` | no |
| edge_zone | Azure Extended Zone of the account. Changing it creates a new account. | `string` | `null` | no |
| encryption_scopes | Encryption scopes, so containers can use their own keys, keyed by any name that stays stable:<br/>- `source`: `Microsoft.Storage` (default) or `Microsoft.KeyVault` with `key_vault_key_id`.<br/>- `infrastructure_encryption_required` and `name`: 4-63 letters and digits; defaults to the key. | <pre>map(object({<br/>    source                             = optional(string, "Microsoft.Storage")<br/>    key_vault_key_id                   = optional(string)<br/>    infrastructure_encryption_required = optional(bool)<br/>    name                               = optional(string)<br/>  }))</pre> | `{}` | no |
| https_traffic_only_enabled | Reject unencrypted HTTP requests. | `bool` | `true` | no |
| immutability_policy | Account-level immutability (WORM) that applies to every blob unless a container sets its own:<br/>- `state`: `Disabled`, `Unlocked` or `Locked`. Azure creates accounts with an unlocked policy only: deploy `Unlocked` first and change it to `Locked` in a later apply. A locked policy can never be removed or shortened.<br/>- `period_since_creation_in_days` and `allow_protected_append_writes`.<br/>Needs `blob_properties.versioning_enabled`. Changing it from null creates a new account. | <pre>object({<br/>    state                         = string<br/>    period_since_creation_in_days = number<br/>    allow_protected_append_writes = optional(bool, false)<br/>  })</pre> | `null` | no |
| infrastructure_encryption_enabled | Encrypt data a second time at the infrastructure level. Changing it creates a new account. | `bool` | `false` | no |
| is_hns_enabled | Enable the hierarchical namespace, which makes the account an Azure Data Lake Storage Gen2 account. Needed for `sftp_enabled`, `nfsv3_enabled` and `data_lake_filesystems`. Changing it creates a new account. | `bool` | `false` | no |
| large_file_share_enabled | Allow file shares up to 100 TiB. It cannot be turned off once on. | `bool` | `false` | no |
| local_user_enabled | Allow `local_users`, which sign in to SFTP or SMB without Microsoft Entra ID. Off by default. | `bool` | `false` | no |
| local_users | Local users that sign in over SFTP or SMB, keyed by any name that stays stable; need `local_user_enabled`:<br/>- `name`: defaults to the key. `home_directory`.<br/>- `ssh_authorized_keys` (`key`, `description`): public keys of type `ssh-ed25519`, or `ssh-rsa` of 2048 bits or more. `ssh_key_enabled` defaults to whether keys are given.<br/>- `ssh_password_enabled`: generate a password, returned in the `local_user_passwords` output.<br/>- `permission_scopes`: per container or share, with `service` (`blob` or `file`), `resource_name` and `create`, `delete`, `list`, `read`, `write`. | <pre>map(object({<br/>    name                 = optional(string)<br/>    home_directory       = optional(string)<br/>    ssh_key_enabled      = optional(bool)<br/>    ssh_password_enabled = optional(bool, false)<br/>    ssh_authorized_keys = optional(list(object({<br/>      key         = string<br/>      description = optional(string)<br/>    })), [])<br/>    permission_scopes = optional(list(object({<br/>      service       = string<br/>      resource_name = string<br/>      create        = optional(bool, false)<br/>      delete        = optional(bool, false)<br/>      list          = optional(bool, false)<br/>      read          = optional(bool, false)<br/>      write         = optional(bool, false)<br/>    })), [])<br/>  }))</pre> | `{}` | no |
| lock | Management lock on the account:<br/>- `kind`: `CanNotDelete` or `ReadOnly`. ReadOnly also blocks listing keys and many data operations through the portal. With a ReadOnly lock already in place, changes under the account need three applies: remove the lock, make the changes, then restore the lock.<br/>- `name`: lock name; defaults to `lock-<kind>`.<br/>- `notes`: why the lock exists. | <pre>object({<br/>    kind  = string<br/>    name  = optional(string)<br/>    notes = optional(string)<br/>  })</pre> | `null` | no |
| managed_identities | Managed identities of the account, used for example for customer-managed keys:<br/>- `system_assigned`: create a system-assigned identity.<br/>- `user_assigned_resource_ids`: IDs of user-assigned identities. | <pre>object({<br/>    system_assigned            = optional(bool, false)<br/>    user_assigned_resource_ids = optional(set(string), [])<br/>  })</pre> | `{}` | no |
| management_policy_rules | Lifecycle management rules, keyed by rule name:<br/>- `enabled` (default `true`), `blob_types` (default `blockBlob`), `prefix_match` and `match_blob_index_tags` (`name`, `operation` `==`, `value`).<br/>- `base_blob`: tier to cool, cold or archive, or delete, after days since modification, last access, creation or last tier change; `auto_tier_to_hot_from_cool_enabled`.<br/>- `snapshot` and `version`: tier or delete snapshots and previous versions after days since creation.<br/>Every action takes the argument names of `azurerm_storage_management_policy`, such as `delete_after_days_since_modification_greater_than`. | <pre>map(object({<br/>    enabled      = optional(bool, true)<br/>    blob_types   = optional(set(string), ["blockBlob"])<br/>    prefix_match = optional(set(string))<br/>    match_blob_index_tags = optional(list(object({<br/>      name      = string<br/>      operation = optional(string, "==")<br/>      value     = string<br/>    })), [])<br/>    base_blob = optional(object({<br/>      auto_tier_to_hot_from_cool_enabled                             = optional(bool)<br/>      tier_to_cool_after_days_since_modification_greater_than        = optional(number)<br/>      tier_to_cool_after_days_since_last_access_time_greater_than    = optional(number)<br/>      tier_to_cool_after_days_since_creation_greater_than            = optional(number)<br/>      tier_to_cold_after_days_since_modification_greater_than        = optional(number)<br/>      tier_to_cold_after_days_since_last_access_time_greater_than    = optional(number)<br/>      tier_to_cold_after_days_since_creation_greater_than            = optional(number)<br/>      tier_to_archive_after_days_since_modification_greater_than     = optional(number)<br/>      tier_to_archive_after_days_since_last_access_time_greater_than = optional(number)<br/>      tier_to_archive_after_days_since_creation_greater_than         = optional(number)<br/>      tier_to_archive_after_days_since_last_tier_change_greater_than = optional(number)<br/>      delete_after_days_since_modification_greater_than              = optional(number)<br/>      delete_after_days_since_last_access_time_greater_than          = optional(number)<br/>      delete_after_days_since_creation_greater_than                  = optional(number)<br/>    }))<br/>    snapshot = optional(object({<br/>      change_tier_to_cool_after_days_since_creation                  = optional(number)<br/>      tier_to_cold_after_days_since_creation_greater_than            = optional(number)<br/>      change_tier_to_archive_after_days_since_creation               = optional(number)<br/>      tier_to_archive_after_days_since_last_tier_change_greater_than = optional(number)<br/>      delete_after_days_since_creation_greater_than                  = optional(number)<br/>    }))<br/>    version = optional(object({<br/>      change_tier_to_cool_after_days_since_creation                  = optional(number)<br/>      tier_to_cold_after_days_since_creation_greater_than            = optional(number)<br/>      change_tier_to_archive_after_days_since_creation               = optional(number)<br/>      tier_to_archive_after_days_since_last_tier_change_greater_than = optional(number)<br/>      delete_after_days_since_creation                               = optional(number)<br/>    }))<br/>  }))</pre> | `{}` | no |
| min_tls_version | Minimum TLS version. Only `TLS1_2` is accepted by every supported azurerm version; older versions are retired by Azure. | `string` | `"TLS1_2"` | no |
| network_rules | Network rules of the public endpoints:<br/>- `default_action`: `Deny` (default) or `Allow` for traffic no rule matches.<br/>- `bypass`: services that pass anyway: any of `AzureServices` (default), `Logging`, `Metrics`, or `None`.<br/>- `ip_rules`: public IP addresses or CIDR ranges allowed in; ranges must be larger than /31.<br/>- `virtual_network_subnet_ids`: subnets with the `Microsoft.Storage` service endpoint allowed in.<br/>- `private_link_access`: resource instances allowed in, such as an Azure Synapse workspace, by `endpoint_resource_id` and optional `endpoint_tenant_id`. | <pre>object({<br/>    default_action             = optional(string, "Deny")<br/>    bypass                     = optional(set(string), ["AzureServices"])<br/>    ip_rules                   = optional(set(string), [])<br/>    virtual_network_subnet_ids = optional(set(string), [])<br/>    private_link_access = optional(list(object({<br/>      endpoint_resource_id = string<br/>      endpoint_tenant_id   = optional(string)<br/>    })), [])<br/>  })</pre> | `{}` | no |
| nfsv3_enabled | Allow NFSv3 access to blobs. Needs `is_hns_enabled`, and network rules that deny public access. Changing it creates a new account. | `bool` | `false` | no |
| object_replications | Asynchronous copies of blobs to other accounts, keyed by any name that stays stable. Both accounts need blob versioning, and this one the change feed:<br/>- `destination_storage_account_id` and `metrics_enabled`.<br/>- `rules`: `source_container_name`, `destination_container_name`, optional `copy_blobs_created_after` (`OnlyNewObjects`, `Everything` or a date) and `filter_out_blobs_with_prefix`. Despite its name, the provider's prefix filter selects the blobs to copy: only blobs whose names start with one of the prefixes are replicated. | <pre>map(object({<br/>    destination_storage_account_id = string<br/>    metrics_enabled                = optional(bool)<br/>    rules = list(object({<br/>      source_container_name        = string<br/>      destination_container_name   = string<br/>      copy_blobs_created_after     = optional(string)<br/>      filter_out_blobs_with_prefix = optional(set(string))<br/>    }))<br/>  }))</pre> | `{}` | no |
| private_endpoints | Private endpoints of the account, one per service, keyed by any name that stays stable:<br/>- `subresource_name`: `blob`, `file`, `queue`, `table`, `web` or `dfs`, or their `_secondary` variants for read-access geo-replication.<br/>- `subnet_resource_id`, and `private_dns_zone_resource_ids` of the matching `privatelink.<service>.core.windows.net` zone.<br/>- `name`, `private_service_connection_name`, `network_interface_name`, `private_dns_zone_group_name`: default to names derived from the account.<br/>- `ip_configurations`: static private IP addresses, by name.<br/>- `is_manual_connection` with `request_message`, `edge_zone`, and `location`, `resource_group_name`, `tags` that default to the account's. | <pre>map(object({<br/>    subresource_name                = string<br/>    subnet_resource_id              = string<br/>    private_dns_zone_resource_ids   = optional(set(string), [])<br/>    private_dns_zone_group_name     = optional(string, "default")<br/>    name                            = optional(string)<br/>    private_service_connection_name = optional(string)<br/>    network_interface_name          = optional(string)<br/>    is_manual_connection            = optional(bool, false)<br/>    request_message                 = optional(string)<br/>    edge_zone                       = optional(string)<br/>    location                        = optional(string)<br/>    resource_group_name             = optional(string)<br/>    tags                            = optional(map(string))<br/>    ip_configurations = optional(map(object({<br/>      name               = optional(string)<br/>      private_ip_address = string<br/>    })), {})<br/>  }))</pre> | `{}` | no |
| provisioned_billing_model_version | Billing model of premium file shares: `V2` for provisioned v2, or `null`. | `string` | `null` | no |
| public_network_access_enabled | Allow access over the public endpoints, filtered by `network_rules`. Off by default; reach the account through private endpoints, or turn it on and allow your addresses in `network_rules`. | `bool` | `false` | no |
| queue_encryption_key_type | Key that encrypts queues: `Service` (default) or `Account`, which customer-managed keys also cover. Changing it creates a new account. | `string` | `"Service"` | no |
| queue_properties | Queue service settings:<br/>- `logging`: `version` (default `1.0`), `delete`, `read` and `write` (default `true`), `retention_policy_days`.<br/>- `hour_metrics` and `minute_metrics`: `version` (default `1.0`), `include_apis`, `retention_policy_days`.<br/>- Up to five `cors_rules`. | <pre>object({<br/>    logging = optional(object({<br/>      version               = optional(string, "1.0")<br/>      delete                = optional(bool, true)<br/>      read                  = optional(bool, true)<br/>      write                 = optional(bool, true)<br/>      retention_policy_days = optional(number)<br/>    }))<br/>    hour_metrics = optional(object({<br/>      version               = optional(string, "1.0")<br/>      include_apis          = optional(bool, true)<br/>      retention_policy_days = optional(number)<br/>    }))<br/>    minute_metrics = optional(object({<br/>      version               = optional(string, "1.0")<br/>      include_apis          = optional(bool, true)<br/>      retention_policy_days = optional(number)<br/>    }))<br/>    cors_rules = optional(list(object({<br/>      allowed_headers    = list(string)<br/>      allowed_methods    = list(string)<br/>      allowed_origins    = list(string)<br/>      exposed_headers    = list(string)<br/>      max_age_in_seconds = number<br/>    })), [])<br/>  })</pre> | `null` | no |
| queues | Queues, keyed by any name that stays stable: `name` (defaults to the key) and `metadata`. | <pre>map(object({<br/>    name     = optional(string)<br/>    metadata = optional(map(string))<br/>  }))</pre> | `{}` | no |
| role_assignments | Role assignments on the account, keyed by any name that stays stable, such as `Storage Blob Data Contributor` for an application:<br/>- `role_definition_id_or_name`: built-in role name, or a role definition ID starting with `/`.<br/>- `principal_id`: object ID of the user, group, service principal or managed identity.<br/>- `principal_type`: `User`, `Group` or `ServicePrincipal`. Set it for principals created in the same run to avoid replication delays.<br/>- `description`, `condition`, `condition_version`: optional description and ABAC condition, such as limiting access to one container.<br/>- `skip_service_principal_aad_check`: skip the Entra ID check for a service principal created in the same run.<br/>- `delegated_managed_identity_resource_id`: managed identity for cross-tenant scenarios. | <pre>map(object({<br/>    role_definition_id_or_name             = string<br/>    principal_id                           = string<br/>    principal_type                         = optional(string)<br/>    description                            = optional(string)<br/>    condition                              = optional(string)<br/>    condition_version                      = optional(string)<br/>    skip_service_principal_aad_check       = optional(bool, false)<br/>    delegated_managed_identity_resource_id = optional(string)<br/>  }))</pre> | `{}` | no |
| routing | Network routing preference: `choice` (`MicrosoftRouting`, the default, or `InternetRouting`), and whether to publish `publish_internet_endpoints` and `publish_microsoft_endpoints`. | <pre>object({<br/>    choice                      = optional(string, "MicrosoftRouting")<br/>    publish_internet_endpoints  = optional(bool, false)<br/>    publish_microsoft_endpoints = optional(bool, false)<br/>  })</pre> | `null` | no |
| sas_policy | Recommended maximum validity of SAS tokens: `expiration_period` as `DD.HH:MM:SS`, such as `1.00:00:00`, and `expiration_action`: `Log` (default) or `Block`. | <pre>object({<br/>    expiration_period = string<br/>    expiration_action = optional(string, "Log")<br/>  })</pre> | `null` | no |
| sftp_enabled | Allow SFTP access for `local_users`. Needs `is_hns_enabled` and `local_user_enabled`. | `bool` | `false` | no |
| share_properties | File service settings:<br/>- `retention_days`: keep deleted shares for 1-365 days (default 7), or `0` to turn share soft delete off.<br/>- `smb`: `versions` (`SMB2.1`, `SMB3.0`, `SMB3.1.1`), `authentication_types` (`NTLMv2`, `Kerberos`), `kerberos_ticket_encryption_type` (`RC4-HMAC`, `AES-256`), `channel_encryption_type` (`AES-128-CCM`, `AES-128-GCM`, `AES-256-GCM`) and `multichannel_enabled` for premium shares.<br/>- Up to five `cors_rules`. | <pre>object({<br/>    retention_days = optional(number, 7)<br/>    smb = optional(object({<br/>      versions                        = optional(set(string))<br/>      authentication_types            = optional(set(string))<br/>      kerberos_ticket_encryption_type = optional(set(string))<br/>      channel_encryption_type         = optional(set(string))<br/>      multichannel_enabled            = optional(bool)<br/>    }))<br/>    cors_rules = optional(list(object({<br/>      allowed_headers    = list(string)<br/>      allowed_methods    = list(string)<br/>      allowed_origins    = list(string)<br/>      exposed_headers    = list(string)<br/>      max_age_in_seconds = number<br/>    })), [])<br/>  })</pre> | `null` | no |
| shared_access_key_enabled | Allow the account keys and SAS tokens signed with them. Off by default, so every request uses Microsoft Entra ID; configure the azurerm provider with `storage_use_azuread = true`. Some services, such as Azure Functions on a consumption plan, still need keys. | `bool` | `false` | no |
| shares | File shares, keyed by any name that stays stable:<br/>- `quota` in GiB (1-102400), `name` (defaults to the key), `metadata`.<br/>- `access_tier`: `TransactionOptimized`, `Hot`, `Cool` or `Premium`.<br/>- `enabled_protocol`: `SMB` (default) or `NFS` for premium file accounts.<br/>- `acls`: stored access policies with an `id` and `access_policies` (`permissions` such as `rwdl`, `start`, `expiry`). | <pre>map(object({<br/>    quota            = number<br/>    name             = optional(string)<br/>    access_tier      = optional(string)<br/>    enabled_protocol = optional(string, "SMB")<br/>    metadata         = optional(map(string))<br/>    acls = optional(list(object({<br/>      id = string<br/>      access_policies = optional(list(object({<br/>        permissions = string<br/>        start       = optional(string)<br/>        expiry      = optional(string)<br/>      })), [])<br/>    })), [])<br/>  }))</pre> | `{}` | no |
| static_website | Host a static website from the `$web` container: `index_document` and `error_404_document`. | <pre>object({<br/>    index_document     = optional(string, "index.html")<br/>    error_404_document = optional(string)<br/>  })</pre> | `null` | no |
| table_encryption_key_type | Key that encrypts tables: `Service` (default) or `Account`, which customer-managed keys also cover. Changing it creates a new account. | `string` | `"Service"` | no |
| table_properties | Table service settings, with the same `logging`, `hour_metrics`, `minute_metrics` and `cors_rules` as `queue_properties`. | <pre>object({<br/>    logging = optional(object({<br/>      version               = optional(string, "1.0")<br/>      delete                = optional(bool, true)<br/>      read                  = optional(bool, true)<br/>      write                 = optional(bool, true)<br/>      retention_policy_days = optional(number)<br/>    }))<br/>    hour_metrics = optional(object({<br/>      version               = optional(string, "1.0")<br/>      include_apis          = optional(bool, true)<br/>      retention_policy_days = optional(number)<br/>    }))<br/>    minute_metrics = optional(object({<br/>      version               = optional(string, "1.0")<br/>      include_apis          = optional(bool, true)<br/>      retention_policy_days = optional(number)<br/>    }))<br/>    cors_rules = optional(list(object({<br/>      allowed_headers    = list(string)<br/>      allowed_methods    = list(string)<br/>      allowed_origins    = list(string)<br/>      exposed_headers    = list(string)<br/>      max_age_in_seconds = number<br/>    })), [])<br/>  })</pre> | `null` | no |
| tables | Tables, keyed by any name that stays stable: `name` (defaults to the key) and `acls`, stored access policies with an `id` and `access_policies` (`permissions` such as `raud`, `start`, `expiry`). | <pre>map(object({<br/>    name = optional(string)<br/>    acls = optional(list(object({<br/>      id = string<br/>      access_policies = optional(list(object({<br/>        permissions = string<br/>        start       = string<br/>        expiry      = string<br/>      })), [])<br/>    })), [])<br/>  }))</pre> | `{}` | no |
| tags | Tags assigned to the account and, unless they set their own, its private endpoints. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| container_ids | Resource IDs of the containers, by the keys of `containers`. |
| data_lake_filesystem_ids | IDs of the Data Lake filesystems, by the keys of `data_lake_filesystems`. |
| encryption_scope_ids | IDs of the encryption scopes, by the keys of `encryption_scopes`. |
| id | Resource ID of the account. |
| local_user_passwords | Generated passwords of the local users with `ssh_password_enabled`, by the keys of `local_users`. |
| name | Name of the account. |
| object_replication_ids | Source and destination policy IDs of the object replications, by the keys of `object_replications`; the destination ID is needed on the other account. |
| primary_access_key | Primary access key, when `shared_access_key_enabled` is on. |
| primary_connection_string | Primary connection string, when `shared_access_key_enabled` is on. |
| primary_endpoints | Primary endpoints of the account's services: `blob`, `dfs`, `file`, `queue`, `table` and `web`. |
| principal_id | Object ID of the system-assigned identity, or null without one. |
| private_endpoints | Private endpoints by the keys of `private_endpoints`: `id` and the `private_ip_address` of the connection. |
| queue_ids | Resource IDs of the queues, by the keys of `queues`. |
| resource | The whole `azurerm_storage_account` resource. Sensitive, because it includes the access keys. |
| role_assignment_ids | IDs of the role assignments, by the keys of `role_assignments`. |
| secondary_endpoints | Secondary endpoints of read-access geo-redundant accounts; an unavailable endpoint is null. |
| share_ids | Resource IDs of the file shares, by the keys of `shares`. |
| share_urls | URLs of the file shares, by the keys of `shares`. |
| table_ids | Resource IDs of the tables, by the keys of `tables`. |
<!-- END_TF_DOCS -->

## License

This project is licensed under the [MIT License](LICENSE).
