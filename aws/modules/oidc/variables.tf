variable "git_repository" {
  description = "GitHub repository allowed to assume the role, in owner/repo format."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.git_repository))
    error_message = "git_repository must be in owner/repo format, without a URL or .git suffix."
  }
}

variable "branch" {
  description = "GitHub branch allowed to assume the role."
  type        = string
  default     = "main"

  validation {
    condition     = length(trimspace(var.branch)) > 0
    error_message = "branch must not be empty."
  }
}

variable "project_name" {
  description = "Project prefix used to scope ECR, CloudWatch Logs, and ECS task-role access."
  type        = string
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
