variable "name" {
  description = "Name of the storage account, globally unique. Changing it creates a new account."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "The name must be 3-24 lowercase letters and digits."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group to create the account in."
  type        = string
  nullable    = false
}

variable "location" {
  description = "Azure region of the account, such as `westeurope`."
  type        = string
  nullable    = false
}

variable "tags" {
  description = "Tags assigned to the account and, unless they set their own, its private endpoints."
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "account_kind" {
  description = "`StorageV2` (default), `BlockBlobStorage` or `FileStorage` for premium block blobs or files, or the legacy `Storage` and `BlobStorage`."
  type        = string
  default     = "StorageV2"
  nullable    = false

  validation {
    condition     = contains(["StorageV2", "BlockBlobStorage", "FileStorage", "Storage", "BlobStorage"], var.account_kind)
    error_message = "account_kind must be StorageV2, BlockBlobStorage, FileStorage, Storage or BlobStorage."
  }
}

variable "account_tier" {
  description = "`Standard` (default) or `Premium`. Changing it creates a new account."
  type        = string
  default     = "Standard"
  nullable    = false

  validation {
    condition     = contains(["Standard", "Premium"], var.account_tier)
    error_message = "account_tier must be Standard or Premium."
  }
}

variable "account_replication_type" {
  description = "Redundancy: `ZRS` (default, three zones in the region), `LRS`, `GRS`, `RAGRS`, `GZRS` or `RAGZRS`."
  type        = string
  default     = "ZRS"
  nullable    = false

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS", "GZRS", "RAGZRS"], var.account_replication_type)
    error_message = "account_replication_type must be LRS, ZRS, GRS, RAGRS, GZRS or RAGZRS."
  }

  validation {
    condition     = var.account_kind != "BlobStorage" || contains(["LRS", "GRS", "RAGRS"], var.account_replication_type)
    error_message = "BlobStorage accounts take LRS, GRS or RAGRS replication."
  }
}

variable "access_tier" {
  description = "Default access tier of blobs: `Hot`, `Cool`, `Cold`, or `Premium` for premium accounts. `null` (default) lets Azure choose, which is `Hot` where a tier applies; `BlockBlobStorage` and `Storage` accounts take no tier."
  type        = string
  default     = null

  validation {
    condition     = var.access_tier == null || contains(["Hot", "Cool", "Cold", "Premium"], coalesce(var.access_tier, "-"))
    error_message = "access_tier must be Hot, Cool, Cold or Premium."
  }

  validation {
    condition     = var.access_tier == null || contains(["StorageV2", "BlobStorage", "FileStorage"], var.account_kind)
    error_message = "access_tier applies only to StorageV2, BlobStorage and FileStorage accounts; leave it null for others."
  }
}

variable "provisioned_billing_model_version" {
  description = "Billing model of premium file shares: `V2` for provisioned v2, or `null`."
  type        = string
  default     = null
}

variable "edge_zone" {
  description = "Azure Extended Zone of the account. Changing it creates a new account."
  type        = string
  default     = null
}

variable "dns_endpoint_type" {
  description = "`Standard` (default) or `AzureDnsZone` for accounts beyond the standard per-subscription limit. Changing it creates a new account."
  type        = string
  default     = "Standard"
  nullable    = false

  validation {
    condition     = contains(["Standard", "AzureDnsZone"], var.dns_endpoint_type)
    error_message = "dns_endpoint_type must be Standard or AzureDnsZone."
  }
}

variable "https_traffic_only_enabled" {
  description = "Reject unencrypted HTTP requests."
  type        = bool
  default     = true
  nullable    = false
}

variable "min_tls_version" {
  description = "Minimum TLS version. Only `TLS1_2` is accepted by every supported azurerm version; older versions are retired by Azure."
  type        = string
  default     = "TLS1_2"
  nullable    = false

  validation {
    condition     = var.min_tls_version == "TLS1_2"
    error_message = "min_tls_version must be TLS1_2."
  }
}

variable "shared_access_key_enabled" {
  description = "Allow the account keys and SAS tokens signed with them. Off by default, so every request uses Microsoft Entra ID; configure the azurerm provider with `storage_use_azuread = true`. Some services, such as Azure Functions on a consumption plan, still need keys."
  type        = bool
  default     = false
  nullable    = false
}

variable "default_to_oauth_authentication" {
  description = "Make the Azure portal use Microsoft Entra ID instead of account keys."
  type        = bool
  default     = true
  nullable    = false
}

variable "allow_nested_items_to_be_public" {
  description = "Allow containers with anonymous read access. Needed for `containers` with an `access_type` other than `private`."
  type        = bool
  default     = false
  nullable    = false
}

variable "public_network_access_enabled" {
  description = "Allow access over the public endpoints, filtered by `network_rules`. Off by default; reach the account through private endpoints, or turn it on and allow your addresses in `network_rules`."
  type        = bool
  default     = false
  nullable    = false
}

variable "cross_tenant_replication_enabled" {
  description = "Allow object replication to accounts in other Microsoft Entra tenants."
  type        = bool
  default     = false
  nullable    = false
}

variable "allowed_copy_scope" {
  description = "Restrict copy operations to accounts in the same tenant (`AAD`) or with private links to the same network (`PrivateLink`); `null` allows any source."
  type        = string
  default     = null

  validation {
    condition     = var.allowed_copy_scope == null || contains(["AAD", "PrivateLink"], coalesce(var.allowed_copy_scope, "-"))
    error_message = "allowed_copy_scope must be AAD, PrivateLink or null."
  }
}

variable "infrastructure_encryption_enabled" {
  description = "Encrypt data a second time at the infrastructure level. Changing it creates a new account."
  type        = bool
  default     = false
  nullable    = false
}

variable "queue_encryption_key_type" {
  description = "Key that encrypts queues: `Service` (default) or `Account`, which customer-managed keys also cover. Changing it creates a new account."
  type        = string
  default     = "Service"
  nullable    = false

  validation {
    condition     = contains(["Service", "Account"], var.queue_encryption_key_type)
    error_message = "queue_encryption_key_type must be Service or Account."
  }
}

variable "table_encryption_key_type" {
  description = "Key that encrypts tables: `Service` (default) or `Account`, which customer-managed keys also cover. Changing it creates a new account."
  type        = string
  default     = "Service"
  nullable    = false

  validation {
    condition     = contains(["Service", "Account"], var.table_encryption_key_type)
    error_message = "table_encryption_key_type must be Service or Account."
  }
}

variable "is_hns_enabled" {
  description = "Enable the hierarchical namespace, which makes the account an Azure Data Lake Storage Gen2 account. Needed for `sftp_enabled`, `nfsv3_enabled` and `data_lake_filesystems`. Changing it creates a new account."
  type        = bool
  default     = false
  nullable    = false
}

variable "nfsv3_enabled" {
  description = "Allow NFSv3 access to blobs. Needs `is_hns_enabled`, and network rules that deny public access. Changing it creates a new account."
  type        = bool
  default     = false
  nullable    = false

  validation {
    condition     = !var.nfsv3_enabled || var.is_hns_enabled
    error_message = "nfsv3_enabled needs is_hns_enabled."
  }
}

variable "sftp_enabled" {
  description = "Allow SFTP access for `local_users`. Needs `is_hns_enabled` and `local_user_enabled`."
  type        = bool
  default     = false
  nullable    = false

  validation {
    condition     = !var.sftp_enabled || (var.is_hns_enabled && var.local_user_enabled)
    error_message = "sftp_enabled needs is_hns_enabled and local_user_enabled."
  }
}

variable "local_user_enabled" {
  description = "Allow `local_users`, which sign in to SFTP or SMB without Microsoft Entra ID. Off by default."
  type        = bool
  default     = false
  nullable    = false
}

variable "large_file_share_enabled" {
  description = "Allow file shares up to 100 TiB. It cannot be turned off once on."
  type        = bool
  default     = false
  nullable    = false
}

variable "managed_identities" {
  description = <<-EOT
    Managed identities of the account, used for example for customer-managed keys:
    - `system_assigned`: create a system-assigned identity.
    - `user_assigned_resource_ids`: IDs of user-assigned identities.
  EOT
  type = object({
    system_assigned            = optional(bool, false)
    user_assigned_resource_ids = optional(set(string), [])
  })
  default  = {}
  nullable = false
}

variable "customer_managed_key" {
  description = <<-EOT
    Encrypt the account with a key from Key Vault instead of a Microsoft-managed key:
    - `key_vault_key_id`: versionless key ID, such as the `key_ids` output of the Think-Cube key-vault module, so the account follows key rotations.
    - `user_assigned_identity_id`: identity that reads the key; without it, the system-assigned identity is used.
    - `federated_identity_client_id`: client ID of a multi-tenant application, for a key in another tenant.
  EOT
  type = object({
    key_vault_key_id             = string
    user_assigned_identity_id    = optional(string)
    federated_identity_client_id = optional(string)
  })
  default = null

  validation {
    condition     = var.customer_managed_key == null || try(var.customer_managed_key.user_assigned_identity_id, null) != null || var.managed_identities.system_assigned
    error_message = "A customer-managed key needs user_assigned_identity_id or managed_identities.system_assigned."
  }
}

variable "network_rules" {
  description = <<-EOT
    Network rules of the public endpoints:
    - `default_action`: `Deny` (default) or `Allow` for traffic no rule matches.
    - `bypass`: services that pass anyway: any of `AzureServices` (default), `Logging`, `Metrics`, or `None`.
    - `ip_rules`: public IP addresses or CIDR ranges allowed in; ranges must be larger than /31.
    - `virtual_network_subnet_ids`: subnets with the `Microsoft.Storage` service endpoint allowed in.
    - `private_link_access`: resource instances allowed in, such as an Azure Synapse workspace, by `endpoint_resource_id` and optional `endpoint_tenant_id`.
  EOT
  type = object({
    default_action             = optional(string, "Deny")
    bypass                     = optional(set(string), ["AzureServices"])
    ip_rules                   = optional(set(string), [])
    virtual_network_subnet_ids = optional(set(string), [])
    private_link_access = optional(list(object({
      endpoint_resource_id = string
      endpoint_tenant_id   = optional(string)
    })), [])
  })
  default  = {}
  nullable = false

  validation {
    condition     = contains(["Allow", "Deny"], var.network_rules.default_action) && alltrue([for item in var.network_rules.bypass : contains(["AzureServices", "Logging", "Metrics", "None"], item)])
    error_message = "network_rules.default_action must be Allow or Deny, and bypass may contain AzureServices, Logging, Metrics or None."
  }
}

variable "blob_properties" {
  description = <<-EOT
    Blob service settings; `null` leaves the service at Azure's defaults. By default, deleted blobs and containers are kept for 7 days:
    - `delete_retention_days`: keep deleted blobs for 1-365 days (default 7), or `0` to turn blob soft delete off; `permanent_delete_enabled` allows deleting soft-deleted blobs before then.
    - `container_delete_retention_days`: 1-365 (default 7), or `0` to turn container soft delete off.
    - `versioning_enabled`, `change_feed_enabled` and `change_feed_retention_in_days` (1-146000).
    - `restore_days`: point-in-time restore window; needs versioning, the change feed and a longer delete retention.
    - `last_access_time_enabled`: track access for lifecycle rules based on it.
    - `default_service_version` and up to five `cors_rules`.
  EOT
  type = object({
    delete_retention_days           = optional(number, 7)
    permanent_delete_enabled        = optional(bool, false)
    container_delete_retention_days = optional(number, 7)
    versioning_enabled              = optional(bool, false)
    change_feed_enabled             = optional(bool, false)
    change_feed_retention_in_days   = optional(number)
    restore_days                    = optional(number)
    last_access_time_enabled        = optional(bool, false)
    default_service_version         = optional(string)
    cors_rules = optional(list(object({
      allowed_headers    = list(string)
      allowed_methods    = list(string)
      allowed_origins    = list(string)
      exposed_headers    = list(string)
      max_age_in_seconds = number
    })), [])
  })
  default = {}

  validation {
    condition = var.blob_properties == null || try(var.blob_properties.restore_days, null) == null || (
      try(var.blob_properties.versioning_enabled, false) && try(var.blob_properties.change_feed_enabled, false) &&
      try(var.blob_properties.delete_retention_days, 0) > try(var.blob_properties.restore_days, 0)
    )
    error_message = "restore_days needs versioning_enabled, change_feed_enabled and a delete retention longer than the restore window."
  }

  validation {
    condition = var.blob_properties == null || alltrue([
      for days in [try(var.blob_properties.delete_retention_days, 0), try(var.blob_properties.container_delete_retention_days, 0)] :
      days == 0 || (days >= 1 && days <= 365)
    ])
    error_message = "Blob and container delete retention must be 0 (off) or 1-365 days."
  }

  validation {
    condition     = var.blob_properties == null || length(try(var.blob_properties.cors_rules, [])) <= 5
    error_message = "The blob service takes at most five CORS rules."
  }
}

variable "share_properties" {
  description = <<-EOT
    File service settings:
    - `retention_days`: keep deleted shares for 1-365 days (default 7), or `0` to turn share soft delete off.
    - `smb`: `versions` (`SMB2.1`, `SMB3.0`, `SMB3.1.1`), `authentication_types` (`NTLMv2`, `Kerberos`), `kerberos_ticket_encryption_type` (`RC4-HMAC`, `AES-256`), `channel_encryption_type` (`AES-128-CCM`, `AES-128-GCM`, `AES-256-GCM`) and `multichannel_enabled` for premium shares.
    - Up to five `cors_rules`.
  EOT
  type = object({
    retention_days = optional(number, 7)
    smb = optional(object({
      versions                        = optional(set(string))
      authentication_types            = optional(set(string))
      kerberos_ticket_encryption_type = optional(set(string))
      channel_encryption_type         = optional(set(string))
      multichannel_enabled            = optional(bool)
    }))
    cors_rules = optional(list(object({
      allowed_headers    = list(string)
      allowed_methods    = list(string)
      allowed_origins    = list(string)
      exposed_headers    = list(string)
      max_age_in_seconds = number
    })), [])
  })
  default = null
}

variable "azure_files_authentication" {
  description = <<-EOT
    Identity-based authentication for SMB access to file shares:
    - `directory_type`: `AADKERB` (Microsoft Entra Kerberos), `AD` (on-premises Active Directory) or `AADDS` (Microsoft Entra Domain Services).
    - `default_share_level_permission`: `None` (default), `StorageFileDataSmbShareReader`, `StorageFileDataSmbShareContributor` or `StorageFileDataSmbShareElevatedContributor`.
    - `active_directory`: `domain_name` and `domain_guid`, plus `domain_sid`, `forest_name`, `netbios_domain_name` and `storage_sid` for `AD`.
  EOT
  type = object({
    directory_type                 = string
    default_share_level_permission = optional(string)
    active_directory = optional(object({
      domain_name         = string
      domain_guid         = string
      domain_sid          = optional(string)
      forest_name         = optional(string)
      netbios_domain_name = optional(string)
      storage_sid         = optional(string)
    }))
  })
  default = null

  validation {
    condition     = var.azure_files_authentication == null || contains(["AADKERB", "AD", "AADDS"], try(var.azure_files_authentication.directory_type, ""))
    error_message = "azure_files_authentication.directory_type must be AADKERB, AD or AADDS."
  }
}

variable "custom_domain" {
  description = "Custom domain for the blob endpoint: `name`, and `use_subdomain` to verify it through an `asverify` CNAME record."
  type = object({
    name          = string
    use_subdomain = optional(bool)
  })
  default = null
}

variable "immutability_policy" {
  description = <<-EOT
    Account-level immutability (WORM) that applies to every blob unless a container sets its own:
    - `state`: `Disabled`, `Unlocked` or `Locked`. Azure creates accounts with an unlocked policy only: deploy `Unlocked` first and change it to `Locked` in a later apply. A locked policy can never be removed or shortened.
    - `period_since_creation_in_days` and `allow_protected_append_writes`.
    Needs `blob_properties.versioning_enabled`. Changing it from null creates a new account.
  EOT
  type = object({
    state                         = string
    period_since_creation_in_days = number
    allow_protected_append_writes = optional(bool, false)
  })
  default = null

  validation {
    condition     = var.immutability_policy == null || contains(["Disabled", "Unlocked", "Locked"], try(var.immutability_policy.state, ""))
    error_message = "immutability_policy.state must be Disabled, Unlocked or Locked."
  }
}

variable "routing" {
  description = "Network routing preference: `choice` (`MicrosoftRouting`, the default, or `InternetRouting`), and whether to publish `publish_internet_endpoints` and `publish_microsoft_endpoints`."
  type = object({
    choice                      = optional(string, "MicrosoftRouting")
    publish_internet_endpoints  = optional(bool, false)
    publish_microsoft_endpoints = optional(bool, false)
  })
  default = null

  validation {
    condition     = var.routing == null || contains(["MicrosoftRouting", "InternetRouting"], try(var.routing.choice, ""))
    error_message = "routing.choice must be MicrosoftRouting or InternetRouting."
  }
}

variable "sas_policy" {
  description = "Recommended maximum validity of SAS tokens: `expiration_period` as `DD.HH:MM:SS`, such as `1.00:00:00`, and `expiration_action`: `Log` (default) or `Block`."
  type = object({
    expiration_period = string
    expiration_action = optional(string, "Log")
  })
  default = null

  validation {
    condition     = var.sas_policy == null || contains(["Log", "Block"], try(var.sas_policy.expiration_action, ""))
    error_message = "sas_policy.expiration_action must be Log or Block."
  }
}

variable "static_website" {
  description = "Host a static website from the `$web` container: `index_document` and `error_404_document`."
  type = object({
    index_document     = optional(string, "index.html")
    error_404_document = optional(string)
  })
  default = null
}

variable "queue_properties" {
  description = <<-EOT
    Queue service settings:
    - `logging`: `version` (default `1.0`), `delete`, `read` and `write` (default `true`), `retention_policy_days`.
    - `hour_metrics` and `minute_metrics`: `version` (default `1.0`), `include_apis`, `retention_policy_days`.
    - Up to five `cors_rules`.
  EOT
  type = object({
    logging = optional(object({
      version               = optional(string, "1.0")
      delete                = optional(bool, true)
      read                  = optional(bool, true)
      write                 = optional(bool, true)
      retention_policy_days = optional(number)
    }))
    hour_metrics = optional(object({
      version               = optional(string, "1.0")
      include_apis          = optional(bool, true)
      retention_policy_days = optional(number)
    }))
    minute_metrics = optional(object({
      version               = optional(string, "1.0")
      include_apis          = optional(bool, true)
      retention_policy_days = optional(number)
    }))
    cors_rules = optional(list(object({
      allowed_headers    = list(string)
      allowed_methods    = list(string)
      allowed_origins    = list(string)
      exposed_headers    = list(string)
      max_age_in_seconds = number
    })), [])
  })
  default = null
}

variable "table_properties" {
  description = "Table service settings, with the same `logging`, `hour_metrics`, `minute_metrics` and `cors_rules` as `queue_properties`."
  type = object({
    logging = optional(object({
      version               = optional(string, "1.0")
      delete                = optional(bool, true)
      read                  = optional(bool, true)
      write                 = optional(bool, true)
      retention_policy_days = optional(number)
    }))
    hour_metrics = optional(object({
      version               = optional(string, "1.0")
      include_apis          = optional(bool, true)
      retention_policy_days = optional(number)
    }))
    minute_metrics = optional(object({
      version               = optional(string, "1.0")
      include_apis          = optional(bool, true)
      retention_policy_days = optional(number)
    }))
    cors_rules = optional(list(object({
      allowed_headers    = list(string)
      allowed_methods    = list(string)
      allowed_origins    = list(string)
      exposed_headers    = list(string)
      max_age_in_seconds = number
    })), [])
  })
  default = null
}

variable "encryption_scopes" {
  description = <<-EOT
    Encryption scopes, so containers can use their own keys, keyed by any name that stays stable:
    - `source`: `Microsoft.Storage` (default) or `Microsoft.KeyVault` with `key_vault_key_id`.
    - `infrastructure_encryption_required` and `name`: 4-63 letters and digits; defaults to the key.
  EOT
  type = map(object({
    source                             = optional(string, "Microsoft.Storage")
    key_vault_key_id                   = optional(string)
    infrastructure_encryption_required = optional(bool)
    name                               = optional(string)
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for scope in values(var.encryption_scopes) :
      scope.source == "Microsoft.Storage" ? scope.key_vault_key_id == null : (scope.source == "Microsoft.KeyVault" && scope.key_vault_key_id != null)
    ])
    error_message = "An encryption scope source must be Microsoft.Storage, or Microsoft.KeyVault with a key_vault_key_id."
  }

  validation {
    condition     = alltrue([for key, scope in var.encryption_scopes : can(regex("^[a-zA-Z0-9]{4,63}$", coalesce(scope.name, key)))])
    error_message = "An encryption scope name must be 4-63 letters and digits."
  }
}

variable "containers" {
  description = <<-EOT
    Blob containers, keyed by any name that stays stable:
    - `name`: 3-63 lowercase letters, digits and hyphens; defaults to the key.
    - `access_type`: `private` (default), `blob` or `container`; public access also needs `allow_nested_items_to_be_public`.
    - `default_encryption_scope` and `encryption_scope_override_enabled`, `metadata`.
    - `immutability_policy`: time-based retention with `period_in_days`, `protected_append_writes_enabled`, `protected_append_writes_all_enabled` and `locked`. A locked policy can never be removed.
  EOT
  type = map(object({
    name                              = optional(string)
    access_type                       = optional(string, "private")
    default_encryption_scope          = optional(string)
    encryption_scope_override_enabled = optional(bool)
    metadata                          = optional(map(string))
    immutability_policy = optional(object({
      period_in_days                      = number
      protected_append_writes_enabled     = optional(bool)
      protected_append_writes_all_enabled = optional(bool)
      locked                              = optional(bool, false)
    }))
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for key, container in var.containers :
      coalesce(container.name, key) == "$web" || (
        length(coalesce(container.name, key)) >= 3 && length(coalesce(container.name, key)) <= 63 &&
        can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", coalesce(container.name, key)))
      )
    ])
    error_message = "A container name must be 3-63 lowercase letters, digits and single hyphens, starting and ending with a letter or digit."
  }

  validation {
    condition     = alltrue([for container in values(var.containers) : contains(["private", "blob", "container"], container.access_type)])
    error_message = "A container access_type must be private, blob or container."
  }

  validation {
    condition     = var.allow_nested_items_to_be_public || alltrue([for container in values(var.containers) : container.access_type == "private"])
    error_message = "Public containers need allow_nested_items_to_be_public."
  }
}

variable "data_lake_filesystems" {
  description = <<-EOT
    Data Lake Storage Gen2 filesystems, keyed by any name that stays stable; need `is_hns_enabled`:
    - `name`: defaults to the key. `owner`, `group`, `default_encryption_scope` and `properties`.
    - `aces`: POSIX access control entries with `type` (`user`, `group`, `mask`, `other`), `permissions` such as `rwx`, optional `id` and `scope` (`access` or `default`). The list replaces the root ACL, so include the owning user, owning group and `other` entries (without `id`), and a `mask` when adding named users or groups. An empty list leaves the existing ACL unchanged; to remove an entry, keep a non-empty list without it.
  EOT
  type = map(object({
    name                     = optional(string)
    owner                    = optional(string)
    group                    = optional(string)
    default_encryption_scope = optional(string)
    properties               = optional(map(string))
    aces = optional(list(object({
      type        = string
      permissions = string
      id          = optional(string)
      scope       = optional(string, "access")
    })), [])
  }))
  default  = {}
  nullable = false

  validation {
    condition     = length(var.data_lake_filesystems) == 0 || var.is_hns_enabled
    error_message = "data_lake_filesystems need is_hns_enabled."
  }
}

variable "shares" {
  description = <<-EOT
    File shares, keyed by any name that stays stable:
    - `quota` in GiB (1-102400), `name` (defaults to the key), `metadata`.
    - `access_tier`: `TransactionOptimized`, `Hot`, `Cool` or `Premium`.
    - `enabled_protocol`: `SMB` (default) or `NFS` for premium file accounts.
    - `acls`: stored access policies with an `id` and `access_policies` (`permissions` such as `rwdl`, `start`, `expiry`).
  EOT
  type = map(object({
    quota            = number
    name             = optional(string)
    access_tier      = optional(string)
    enabled_protocol = optional(string, "SMB")
    metadata         = optional(map(string))
    acls = optional(list(object({
      id = string
      access_policies = optional(list(object({
        permissions = string
        start       = optional(string)
        expiry      = optional(string)
      })), [])
    })), [])
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for share in values(var.shares) : share.quota >= 1 && share.quota <= 102400])
    error_message = "A share quota must be between 1 and 102400 GiB."
  }

  validation {
    condition = alltrue([
      for share in values(var.shares) :
      contains(["SMB", "NFS"], share.enabled_protocol) && (share.access_tier == null || contains(["TransactionOptimized", "Hot", "Cool", "Premium"], coalesce(share.access_tier, "-")))
    ])
    error_message = "A share enabled_protocol must be SMB or NFS, and access_tier TransactionOptimized, Hot, Cool or Premium."
  }
}

variable "queues" {
  description = "Queues, keyed by any name that stays stable: `name` (defaults to the key) and `metadata`."
  type = map(object({
    name     = optional(string)
    metadata = optional(map(string))
  }))
  default  = {}
  nullable = false
}

variable "tables" {
  description = "Tables, keyed by any name that stays stable: `name` (defaults to the key) and `acls`, stored access policies with an `id` and `access_policies` (`permissions` such as `raud`, `start`, `expiry`)."
  type = map(object({
    name = optional(string)
    acls = optional(list(object({
      id = string
      access_policies = optional(list(object({
        permissions = string
        start       = string
        expiry      = string
      })), [])
    })), [])
  }))
  default  = {}
  nullable = false
}

variable "local_users" {
  description = <<-EOT
    Local users that sign in over SFTP or SMB, keyed by any name that stays stable; need `local_user_enabled`:
    - `name`: defaults to the key. `home_directory`.
    - `ssh_authorized_keys` (`key`, `description`): public keys of type `ssh-ed25519`, or `ssh-rsa` of 2048 bits or more. `ssh_key_enabled` defaults to whether keys are given.
    - `ssh_password_enabled`: generate a password, returned in the `local_user_passwords` output.
    - `permission_scopes`: per container or share, with `service` (`blob` or `file`), `resource_name` and `create`, `delete`, `list`, `read`, `write`.
  EOT
  type = map(object({
    name                 = optional(string)
    home_directory       = optional(string)
    ssh_key_enabled      = optional(bool)
    ssh_password_enabled = optional(bool, false)
    ssh_authorized_keys = optional(list(object({
      key         = string
      description = optional(string)
    })), [])
    permission_scopes = optional(list(object({
      service       = string
      resource_name = string
      create        = optional(bool, false)
      delete        = optional(bool, false)
      list          = optional(bool, false)
      read          = optional(bool, false)
      write         = optional(bool, false)
    })), [])
  }))
  default  = {}
  nullable = false

  validation {
    condition     = length(var.local_users) == 0 || var.local_user_enabled
    error_message = "local_users need local_user_enabled."
  }

  validation {
    condition     = alltrue(flatten([for user in values(var.local_users) : [for scope in user.permission_scopes : contains(["blob", "file"], scope.service)]]))
    error_message = "A local user permission scope service must be blob or file."
  }

  validation {
    condition = alltrue([
      for user in values(var.local_users) :
      user.ssh_key_enabled == null || (coalesce(user.ssh_key_enabled, false) == (length(user.ssh_authorized_keys) > 0))
    ])
    error_message = "A local user with ssh_key_enabled needs ssh_authorized_keys, and keys need ssh_key_enabled."
  }

  validation {
    condition     = alltrue([for user in values(var.local_users) : length(user.ssh_authorized_keys) > 0 || user.ssh_password_enabled])
    error_message = "A local user needs ssh_authorized_keys or ssh_password_enabled to sign in."
  }
}

variable "management_policy_rules" {
  description = <<-EOT
    Lifecycle management rules, keyed by rule name:
    - `enabled` (default `true`), `blob_types` (default `blockBlob`), `prefix_match` and `match_blob_index_tags` (`name`, `operation` `==`, `value`).
    - `base_blob`: tier to cool, cold or archive, or delete, after days since modification, last access, creation or last tier change; `auto_tier_to_hot_from_cool_enabled`.
    - `snapshot` and `version`: tier or delete snapshots and previous versions after days since creation.
    Every action takes the argument names of `azurerm_storage_management_policy`, such as `delete_after_days_since_modification_greater_than`.
  EOT
  type = map(object({
    enabled      = optional(bool, true)
    blob_types   = optional(set(string), ["blockBlob"])
    prefix_match = optional(set(string))
    match_blob_index_tags = optional(list(object({
      name      = string
      operation = optional(string, "==")
      value     = string
    })), [])
    base_blob = optional(object({
      auto_tier_to_hot_from_cool_enabled                             = optional(bool)
      tier_to_cool_after_days_since_modification_greater_than        = optional(number)
      tier_to_cool_after_days_since_last_access_time_greater_than    = optional(number)
      tier_to_cool_after_days_since_creation_greater_than            = optional(number)
      tier_to_cold_after_days_since_modification_greater_than        = optional(number)
      tier_to_cold_after_days_since_last_access_time_greater_than    = optional(number)
      tier_to_cold_after_days_since_creation_greater_than            = optional(number)
      tier_to_archive_after_days_since_modification_greater_than     = optional(number)
      tier_to_archive_after_days_since_last_access_time_greater_than = optional(number)
      tier_to_archive_after_days_since_creation_greater_than         = optional(number)
      tier_to_archive_after_days_since_last_tier_change_greater_than = optional(number)
      delete_after_days_since_modification_greater_than              = optional(number)
      delete_after_days_since_last_access_time_greater_than          = optional(number)
      delete_after_days_since_creation_greater_than                  = optional(number)
    }))
    snapshot = optional(object({
      change_tier_to_cool_after_days_since_creation                  = optional(number)
      tier_to_cold_after_days_since_creation_greater_than            = optional(number)
      change_tier_to_archive_after_days_since_creation               = optional(number)
      tier_to_archive_after_days_since_last_tier_change_greater_than = optional(number)
      delete_after_days_since_creation_greater_than                  = optional(number)
    }))
    version = optional(object({
      change_tier_to_cool_after_days_since_creation                  = optional(number)
      tier_to_cold_after_days_since_creation_greater_than            = optional(number)
      change_tier_to_archive_after_days_since_creation               = optional(number)
      tier_to_archive_after_days_since_last_tier_change_greater_than = optional(number)
      delete_after_days_since_creation                               = optional(number)
    }))
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for rule in values(var.management_policy_rules) : rule.base_blob != null || rule.snapshot != null || rule.version != null])
    error_message = "A lifecycle rule needs a base_blob, snapshot or version action."
  }

  validation {
    condition     = alltrue(flatten([for rule in values(var.management_policy_rules) : [for type in rule.blob_types : contains(["blockBlob", "appendBlob"], type)]]))
    error_message = "Lifecycle rule blob_types may contain blockBlob and appendBlob."
  }

  # The archive tier exists only for locally and geo-redundant accounts.
  validation {
    condition = contains(["LRS", "GRS", "RAGRS"], var.account_replication_type) || alltrue([
      for rule in values(var.management_policy_rules) : alltrue([
        try(rule.base_blob.tier_to_archive_after_days_since_modification_greater_than, null) == null,
        try(rule.base_blob.tier_to_archive_after_days_since_last_access_time_greater_than, null) == null,
        try(rule.base_blob.tier_to_archive_after_days_since_creation_greater_than, null) == null,
        try(rule.base_blob.tier_to_archive_after_days_since_last_tier_change_greater_than, null) == null,
        try(rule.snapshot.change_tier_to_archive_after_days_since_creation, null) == null,
        try(rule.snapshot.tier_to_archive_after_days_since_last_tier_change_greater_than, null) == null,
        try(rule.version.change_tier_to_archive_after_days_since_creation, null) == null,
        try(rule.version.tier_to_archive_after_days_since_last_tier_change_greater_than, null) == null,
      ])
    ])
    error_message = "Archive actions need account_replication_type LRS, GRS or RAGRS; zone-redundant accounts have no archive tier. Use the cold tier instead."
  }
}

variable "blob_inventory_rules" {
  description = <<-EOT
    Blob inventory reports, keyed by rule name:
    - `storage_container_name`: container that receives the reports.
    - `format` (`Csv` or `Parquet`), `schedule` (`Daily` or `Weekly`), `scope` (`Blob` or `Container`) and `schema_fields` such as `Name` and `Content-Length`.
    - `filter`: `blob_types`, `prefix_match`, `exclude_prefixes`, `include_blob_versions`, `include_deleted`, `include_snapshots`.
  EOT
  type = map(object({
    storage_container_name = string
    schema_fields          = list(string)
    format                 = optional(string, "Parquet")
    schedule               = optional(string, "Weekly")
    scope                  = optional(string, "Blob")
    filter = optional(object({
      blob_types            = set(string)
      prefix_match          = optional(set(string))
      exclude_prefixes      = optional(set(string))
      include_blob_versions = optional(bool)
      include_deleted       = optional(bool)
      include_snapshots     = optional(bool)
    }))
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for rule in values(var.blob_inventory_rules) :
      contains(["Csv", "Parquet"], rule.format) && contains(["Daily", "Weekly"], rule.schedule) && contains(["Blob", "Container"], rule.scope)
    ])
    error_message = "An inventory rule format must be Csv or Parquet, schedule Daily or Weekly, and scope Blob or Container."
  }
}

variable "object_replications" {
  description = <<-EOT
    Asynchronous copies of blobs to other accounts, keyed by any name that stays stable. Both accounts need blob versioning, and this one the change feed:
    - `destination_storage_account_id` and `metrics_enabled`.
    - `rules`: `source_container_name`, `destination_container_name`, optional `copy_blobs_created_after` (`OnlyNewObjects`, `Everything` or a date) and `filter_out_blobs_with_prefix`. Despite its name, the provider's prefix filter selects the blobs to copy: only blobs whose names start with one of the prefixes are replicated.
  EOT
  type = map(object({
    destination_storage_account_id = string
    metrics_enabled                = optional(bool)
    rules = list(object({
      source_container_name        = string
      destination_container_name   = string
      copy_blobs_created_after     = optional(string)
      filter_out_blobs_with_prefix = optional(set(string))
    }))
  }))
  default  = {}
  nullable = false
}

variable "defender" {
  description = <<-EOT
    Microsoft Defender for Storage settings of this account:
    - `override_subscription_settings_enabled`: use these settings instead of the subscription's.
    - `malware_scanning_on_upload_enabled` and `malware_scanning_on_upload_cap_gb_per_month` (`-1` for no cap).
    - `sensitive_data_discovery_enabled` and `scan_results_event_grid_topic_id`.
  EOT
  type = object({
    override_subscription_settings_enabled      = optional(bool, true)
    malware_scanning_on_upload_enabled          = optional(bool, true)
    malware_scanning_on_upload_cap_gb_per_month = optional(number)
    sensitive_data_discovery_enabled            = optional(bool, true)
    scan_results_event_grid_topic_id            = optional(string)
  })
  default = null
}

variable "private_endpoints" {
  description = <<-EOT
    Private endpoints of the account, one per service, keyed by any name that stays stable:
    - `subresource_name`: `blob`, `file`, `queue`, `table`, `web` or `dfs`, or their `_secondary` variants for read-access geo-replication.
    - `subnet_resource_id`, and `private_dns_zone_resource_ids` of the matching `privatelink.<service>.core.windows.net` zone.
    - `name`, `private_service_connection_name`, `network_interface_name`, `private_dns_zone_group_name`: default to names derived from the account.
    - `ip_configurations`: static private IP addresses, by name.
    - `is_manual_connection` with `request_message`, `edge_zone`, and `location`, `resource_group_name`, `tags` that default to the account's.
  EOT
  type = map(object({
    subresource_name                = string
    subnet_resource_id              = string
    private_dns_zone_resource_ids   = optional(set(string), [])
    private_dns_zone_group_name     = optional(string, "default")
    name                            = optional(string)
    private_service_connection_name = optional(string)
    network_interface_name          = optional(string)
    is_manual_connection            = optional(bool, false)
    request_message                 = optional(string)
    edge_zone                       = optional(string)
    location                        = optional(string)
    resource_group_name             = optional(string)
    tags                            = optional(map(string))
    ip_configurations = optional(map(object({
      name               = optional(string)
      private_ip_address = string
    })), {})
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for endpoint in values(var.private_endpoints) : contains([
        "blob", "blob_secondary", "file", "file_secondary", "queue", "queue_secondary",
        "table", "table_secondary", "web", "web_secondary", "dfs", "dfs_secondary",
      ], endpoint.subresource_name)
    ])
    error_message = "A private endpoint subresource_name must be blob, file, queue, table, web or dfs, optionally with _secondary."
  }
}

variable "diagnostic_settings" {
  description = <<-EOT
    Diagnostic settings, keyed by any name that stays stable:
    - `target`: `account` (metrics only), or the `blob`, `file`, `queue` or `table` service (logs and metrics). Use one setting per target.
    - `name`: setting name; defaults to `diag-<key>`.
    - `workspace_resource_id`, `storage_account_resource_id`, `event_hub_authorization_rule_resource_id`, `event_hub_name`, `partner_solution_resource_id`: destinations; set at least one.
    - `log_categories` such as `StorageRead`, `StorageWrite` and `StorageDelete`; when empty, `log_groups` (default `allLogs`).
    - `metric_categories`: defaults to `Transaction`; `Capacity` is also available.
    - `log_analytics_destination_type`: `Dedicated` or `AzureDiagnostics`.
  EOT
  type = map(object({
    target                                   = optional(string, "account")
    name                                     = optional(string)
    workspace_resource_id                    = optional(string)
    storage_account_resource_id              = optional(string)
    event_hub_authorization_rule_resource_id = optional(string)
    event_hub_name                           = optional(string)
    partner_solution_resource_id             = optional(string)
    log_categories                           = optional(set(string), [])
    log_groups                               = optional(set(string), ["allLogs"])
    metric_categories                        = optional(set(string), ["Transaction"])
    log_analytics_destination_type           = optional(string)
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for setting in values(var.diagnostic_settings) : contains(["account", "blob", "file", "queue", "table"], setting.target)])
    error_message = "A diagnostic setting target must be account, blob, file, queue or table."
  }

  validation {
    condition = alltrue([
      for setting in values(var.diagnostic_settings) :
      setting.workspace_resource_id != null || setting.storage_account_resource_id != null || setting.event_hub_authorization_rule_resource_id != null || setting.partner_solution_resource_id != null
    ])
    error_message = "A diagnostic setting needs a workspace, storage account, event hub or partner solution destination."
  }
}

variable "lock" {
  description = <<-EOT
    Management lock on the account:
    - `kind`: `CanNotDelete` or `ReadOnly`. ReadOnly also blocks listing keys and many data operations through the portal. With a ReadOnly lock already in place, changes under the account need three applies: remove the lock, make the changes, then restore the lock.
    - `name`: lock name; defaults to `lock-<kind>`.
    - `notes`: why the lock exists.
  EOT
  type = object({
    kind  = string
    name  = optional(string)
    notes = optional(string)
  })
  default = null

  validation {
    condition     = var.lock == null || contains(["CanNotDelete", "ReadOnly"], try(var.lock.kind, ""))
    error_message = "lock.kind must be CanNotDelete or ReadOnly."
  }
}

variable "role_assignments" {
  description = <<-EOT
    Role assignments on the account, keyed by any name that stays stable, such as `Storage Blob Data Contributor` for an application:
    - `role_definition_id_or_name`: built-in role name, or a role definition ID starting with `/`.
    - `principal_id`: object ID of the user, group, service principal or managed identity.
    - `principal_type`: `User`, `Group` or `ServicePrincipal`. Set it for principals created in the same run to avoid replication delays.
    - `description`, `condition`, `condition_version`: optional description and ABAC condition, such as limiting access to one container.
    - `skip_service_principal_aad_check`: skip the Entra ID check for a service principal created in the same run.
    - `delegated_managed_identity_resource_id`: managed identity for cross-tenant scenarios.
  EOT
  type = map(object({
    role_definition_id_or_name             = string
    principal_id                           = string
    principal_type                         = optional(string)
    description                            = optional(string)
    condition                              = optional(string)
    condition_version                      = optional(string)
    skip_service_principal_aad_check       = optional(bool, false)
    delegated_managed_identity_resource_id = optional(string)
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for assignment in values(var.role_assignments) :
      assignment.principal_type == null || contains(["User", "Group", "ServicePrincipal"], coalesce(assignment.principal_type, "-"))
    ])
    error_message = "principal_type must be User, Group or ServicePrincipal."
  }
}
