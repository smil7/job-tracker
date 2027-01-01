variable "region" {
  type    = string
  default = "us-east-2"
}

variable "profile" {
  description = "Local AWS CLI profile (from `aws login`)"
  type        = string
  default     = "jobtracker"
}

variable "name" {
  description = "Prefix for all resource names. infra/bootstrap uses the same value."
  type        = string
  default     = "jobtracker"
}

variable "alert_email" {
  description = "Gets the alarm and budget emails"
  type        = string
}

variable "image_tag" {
  description = "Image tag in ECR (the git SHA). The deploy workflow replaces it later."
  type        = string
  default     = "bootstrap"
}

variable "desired_count" {
  description = "Number of API tasks. Keep 0 until an image and both secrets exist."
  type        = number
  default     = 0
}

variable "monthly_budget_usd" {
  type    = number
  default = 30
}
