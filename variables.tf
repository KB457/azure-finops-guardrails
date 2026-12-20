variable "subscription_id" {
  type        = string
  description = "Azure subscription to delooy into"
}

variable "alert_email" {
  type        = string
  description = "Email address that receives budget and cost alerts"
}

variable "monthly_budget" {
  type        = number
  description = "Monthly budget in GBP"
  default     = 10
}

variable "location" {
  type        = string
  description = "Azure region for resources"
  default     = "swedencentral"
}