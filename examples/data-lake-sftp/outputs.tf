output "dfs_endpoint" {
  description = "Data Lake endpoint of the account."
  value       = module.storage_account.primary_endpoints.dfs
}

output "sftp_host" {
  description = "Host name the partner connects to with SFTP, as <account>.<user>@<host>."
  value       = "${module.storage_account.name}.blob.core.windows.net"
}
