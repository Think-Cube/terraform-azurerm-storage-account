variable "location" {
  description = "Azure region of the example resources."
  type        = string
  default     = "westeurope"
}

variable "name" {
  description = "Globally unique name of the storage account."
  type        = string
  default     = "stdataprodweu"
}

variable "key_vault_name" {
  description = "Globally unique name of the Key Vault that holds the customer-managed key."
  type        = string
  default     = "kv-data-prod-weu"
}
