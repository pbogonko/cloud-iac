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

variable "git_repository" {
  description = "GitHub repository allowed to assume the deployment role, in owner/repo format."
  type        = string

  default = "pbogonko/cloud-iac"

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.git_repository))
    error_message = "git_repository must be in owner/repo format, without a URL or .git suffix."
  }
}

variable "branch" {
  description = "GitHub branch allowed to assume the deployment role."
  type        = string
  default     = "main"

  validation {
    condition     = length(trimspace(var.branch)) > 0
    error_message = "branch must not be empty."
  }
}

variable "state_bucket_name" {
  description = "Terraform state bucket name; defaults to <project>-tfstate-<AWS account ID>."
  type        = string
  default     = ""
}

variable "state_lock_table_name" {
  description = "Terraform state lock table name; defaults to <project>-terraform-lock."
  type        = string
  default     = ""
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
