variable "aws_region" {
  description = "AWS region for the application infrastructure."
  type        = string
  default     = "eu-north-1"

  validation {
    condition     = var.aws_region == "eu-north-1"
    error_message = "This configuration only supports deploying to eu-north-1."
  }
}

variable "project_name" {
  description = "Name prefix for all AWS resources."
  type        = string
  default     = "cloud-iac"
}

variable "tags" {
  description = "Tags applied to AWS resources."
  type        = map(string)
  default = {
    Environment = "dev"
    Owner       = "Terraform"
  }
}

variable "db_username" {
  description = "PostgreSQL administrator username."
  type        = string
  default     = "appadmin"

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9]{0,62}$", var.db_username))
    error_message = "The PostgreSQL master username must start with a letter and contain only letters and numbers (up to 63 characters)."
  }
}

variable "db_password" {
  description = "PostgreSQL administrator password."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 12
    error_message = "The PostgreSQL password must contain at least 12 characters."
  }
}

variable "frontend_image" {
  description = "Container image for the React frontend."
  type        = string
  default     = "nginx:1.27-alpine"
}

variable "backend_image" {
  description = "Container image for the Node.js Express backend."
  type        = string
  default     = "node:20-alpine"
}

variable "frontend_desired_count" {
  description = "Number of frontend ECS tasks."
  type        = number
  default     = 2
}

variable "backend_desired_count" {
  description = "Number of backend ECS tasks."
  type        = number
  default     = 2
}
