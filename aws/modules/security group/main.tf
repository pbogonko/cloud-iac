locals {
  common_tags = var.tags
}

resource "aws_security_group" "frontend_alb" {
  name        = "${var.name}-frontend-alb"
  description = "Public HTTP access to the frontend load balancer"
  vpc_id      = var.vpc_id
  tags        = merge(local.common_tags, { Name = "${var.name}-frontend-alb" })
}

resource "aws_vpc_security_group_ingress_rule" "frontend_alb_http" {
  security_group_id = aws_security_group.frontend_alb.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  description       = "HTTP from the internet"
}

resource "aws_vpc_security_group_egress_rule" "frontend_alb_all" {
  security_group_id = aws_security_group.frontend_alb.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "frontend" {
  name        = "${var.name}-frontend-tasks"
  description = "Frontend ECS tasks"
  vpc_id      = var.vpc_id
  tags        = merge(local.common_tags, { Name = "${var.name}-frontend-tasks" })
}

resource "aws_vpc_security_group_ingress_rule" "frontend_from_alb" {
  security_group_id            = aws_security_group.frontend.id
  referenced_security_group_id = aws_security_group.frontend_alb.id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
  description                  = "HTTP from the public frontend load balancer"
}

resource "aws_vpc_security_group_egress_rule" "frontend_all" {
  security_group_id = aws_security_group.frontend.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "backend_alb" {
  name        = "${var.name}-backend-alb"
  description = "Internal backend load balancer"
  vpc_id      = var.vpc_id
  tags        = merge(local.common_tags, { Name = "${var.name}-backend-alb" })
}

resource "aws_vpc_security_group_ingress_rule" "backend_alb_from_frontend" {
  security_group_id            = aws_security_group.backend_alb.id
  referenced_security_group_id = aws_security_group.frontend.id
  from_port                    = 3000
  to_port                      = 3000
  ip_protocol                  = "tcp"
  description                  = "Backend traffic from frontend tasks"
}

resource "aws_vpc_security_group_egress_rule" "backend_alb_all" {
  security_group_id = aws_security_group.backend_alb.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "backend" {
  name        = "${var.name}-backend-tasks"
  description = "Backend ECS tasks"
  vpc_id      = var.vpc_id
  tags        = merge(local.common_tags, { Name = "${var.name}-backend-tasks" })
}

resource "aws_vpc_security_group_ingress_rule" "backend_from_alb" {
  security_group_id            = aws_security_group.backend.id
  referenced_security_group_id = aws_security_group.backend_alb.id
  from_port                    = 3000
  to_port                      = 3000
  ip_protocol                  = "tcp"
  description                  = "HTTP from the internal backend load balancer"
}

resource "aws_vpc_security_group_egress_rule" "backend_all" {
  security_group_id = aws_security_group.backend.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "database" {
  name        = "${var.name}-postgres"
  description = "PostgreSQL access from backend tasks"
  vpc_id      = var.vpc_id
  tags        = merge(local.common_tags, { Name = "${var.name}-postgres" })
}

resource "aws_vpc_security_group_ingress_rule" "database_from_backend" {
  security_group_id            = aws_security_group.database.id
  referenced_security_group_id = aws_security_group.backend.id
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
  description                  = "PostgreSQL from backend tasks"
}

resource "aws_security_group" "redis" {
  name        = "${var.name}-redis"
  description = "Redis access from backend tasks"
  vpc_id      = var.vpc_id
  tags        = merge(local.common_tags, { Name = "${var.name}-redis" })
}

resource "aws_vpc_security_group_ingress_rule" "redis_from_backend" {
  security_group_id            = aws_security_group.redis.id
  referenced_security_group_id = aws_security_group.backend.id
  from_port                    = 6379
  to_port                      = 6379
  ip_protocol                  = "tcp"
  description                  = "Redis from backend tasks"
}
