variable "name" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "app_subnet_ids" {
  type = list(string)
}

variable "frontend_security_group_id" {
  type = string
}

variable "backend_security_group_id" {
  type = string
}

variable "frontend_target_group_arn" {
  type = string
}

variable "backend_target_group_arn" {
  type = string
}

variable "frontend_image" {
  type = string
}

variable "backend_image" {
  type = string
}

variable "frontend_desired_count" {
  type = number
}

variable "backend_desired_count" {
  type = number
}

variable "database_host" {
  type = string
}

variable "redis_host" {
  type = string
}

variable "db_username" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "backend_url" {
  type    = string
  default = ""
}

variable "tags" {
  type    = map(string)
  default = {}
}
