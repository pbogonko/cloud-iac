variable "aws_region" {
  description = "AWS region for the state lock table and state bucket."
  type        = string
  default     = "eu-north-1"
}

variable "project_name" {
  description = "Prefix used for the Terraform state resources."
  type        = string
  default     = "cloud-iac"
}

variable "state_bucket_name" {
  description = "Optional globally unique S3 bucket name; defaults to a project and account-specific name."
  type        = string
  default     = ""
}
