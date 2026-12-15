output "blob_endpoint" {
  description = "Blob endpoint of the account."
  value       = module.storage_account.primary_endpoints.blob
}
