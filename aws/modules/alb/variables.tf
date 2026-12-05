variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "app_subnet_ids" {
  type = list(string)
}

variable "frontend_alb_sg_id" {
  type = string
}

variable "internal_alb_sg_id" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
