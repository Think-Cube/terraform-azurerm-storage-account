output "id" {
  description = "Resource ID of the account."
  value       = azurerm_storage_account.this.id
}

output "name" {
  description = "Name of the account."
  value       = azurerm_storage_account.this.name
}

output "primary_endpoints" {
  description = "Primary endpoints of the account's services: `blob`, `dfs`, `file`, `queue`, `table` and `web`."
  value = {
    blob  = azurerm_storage_account.this.primary_blob_endpoint
    dfs   = azurerm_storage_account.this.primary_dfs_endpoint
    file  = azurerm_storage_account.this.primary_file_endpoint
    queue = azurerm_storage_account.this.primary_queue_endpoint
    table = azurerm_storage_account.this.primary_table_endpoint
    web   = azurerm_storage_account.this.primary_web_endpoint
  }
}

output "secondary_endpoints" {
  description = "Secondary endpoints of read-access geo-redundant accounts; an unavailable endpoint is null."
  value = {
    blob  = azurerm_storage_account.this.secondary_blob_endpoint == "" ? null : azurerm_storage_account.this.secondary_blob_endpoint
    dfs   = azurerm_storage_account.this.secondary_dfs_endpoint == "" ? null : azurerm_storage_account.this.secondary_dfs_endpoint
    file  = azurerm_storage_account.this.secondary_file_endpoint == "" ? null : azurerm_storage_account.this.secondary_file_endpoint
    queue = azurerm_storage_account.this.secondary_queue_endpoint == "" ? null : azurerm_storage_account.this.secondary_queue_endpoint
    table = azurerm_storage_account.this.secondary_table_endpoint == "" ? null : azurerm_storage_account.this.secondary_table_endpoint
    web   = azurerm_storage_account.this.secondary_web_endpoint == "" ? null : azurerm_storage_account.this.secondary_web_endpoint
  }
}

output "principal_id" {
  description = "Object ID of the system-assigned identity, or null without one."
  value       = var.managed_identities.system_assigned ? azurerm_storage_account.this.identity[0].principal_id : null
}

output "primary_access_key" {
  description = "Primary access key, when `shared_access_key_enabled` is on."
  value       = azurerm_storage_account.this.primary_access_key
  sensitive   = true
}

output "primary_connection_string" {
  description = "Primary connection string, when `shared_access_key_enabled` is on."
  value       = azurerm_storage_account.this.primary_connection_string
  sensitive   = true
}

output "resource" {
  description = "The whole `azurerm_storage_account` resource. Sensitive, because it includes the access keys."
  value       = azurerm_storage_account.this
  sensitive   = true
}

output "container_ids" {
  description = "Resource IDs of the containers, by the keys of `containers`."
  value       = { for key, container in azurerm_storage_container.this : key => container.id }
}

output "data_lake_filesystem_ids" {
  description = "IDs of the Data Lake filesystems, by the keys of `data_lake_filesystems`."
  value       = { for key, filesystem in azurerm_storage_data_lake_gen2_filesystem.this : key => filesystem.id }
}

output "share_ids" {
  description = "Resource IDs of the file shares, by the keys of `shares`."
  value       = { for key, share in azurerm_storage_share.this : key => share.id }
}

output "share_urls" {
  description = "URLs of the file shares, by the keys of `shares`."
  value       = { for key, share in azurerm_storage_share.this : key => share.url }
}

output "queue_ids" {
  description = "Resource IDs of the queues, by the keys of `queues`."
  value       = { for key, queue in azurerm_storage_queue.this : key => queue.id }
}

output "table_ids" {
  description = "Resource IDs of the tables, by the keys of `tables`."
  value       = { for key, table in azurerm_storage_table.this : key => table.id }
}

output "encryption_scope_ids" {
  description = "IDs of the encryption scopes, by the keys of `encryption_scopes`."
  value       = { for key, scope in azurerm_storage_encryption_scope.this : key => scope.id }
}

output "local_user_passwords" {
  description = "Generated passwords of the local users with `ssh_password_enabled`, by the keys of `local_users`."
  value       = { for key, user in azurerm_storage_account_local_user.this : key => user.password if var.local_users[key].ssh_password_enabled }
  sensitive   = true
}

output "object_replication_ids" {
  description = "Source and destination policy IDs of the object replications, by the keys of `object_replications`; the destination ID is needed on the other account."
  value = {
    for key, replication in azurerm_storage_object_replication.this : key => {
      source      = replication.source_object_replication_id
      destination = replication.destination_object_replication_id
    }
  }
}

output "private_endpoints" {
  description = "Private endpoints by the keys of `private_endpoints`: `id` and the `private_ip_address` of the connection."
  value = {
    for key, endpoint in azurerm_private_endpoint.this : key => {
      id                 = endpoint.id
      private_ip_address = endpoint.private_service_connection[0].private_ip_address
    }
  }
}

output "role_assignment_ids" {
  description = "IDs of the role assignments, by the keys of `role_assignments`."
  value       = { for key, assignment in azurerm_role_assignment.this : key => assignment.id }
}
