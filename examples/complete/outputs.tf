output "storage_account_id" {
  description = "Resource ID of the account."
  value       = module.storage_account.id
}

output "private_endpoint_ip_addresses" {
  description = "Private IP addresses of the blob and file endpoints."
  value       = { for key, endpoint in module.storage_account.private_endpoints : key => endpoint.private_ip_address }
}
