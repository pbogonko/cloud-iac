variable "name" {
  type = string
}

variable "database_subnet_ids" {
  type = list(string)
}

variable "database_security_group_id" {
  type = string
}

variable "db_username" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "db_name" {
  type    = string
  default = "appdb"
}

variable "instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "tags" {
  type    = map(string)
  default = {}
}
