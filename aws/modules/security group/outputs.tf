output "frontend_alb_security_group_id" {
  value = aws_security_group.frontend_alb.id
}

output "frontend_security_group_id" {
  value = aws_security_group.frontend.id
}

output "backend_alb_security_group_id" {
  value = aws_security_group.backend_alb.id
}

output "backend_security_group_id" {
  value = aws_security_group.backend.id
}

output "database_security_group_id" {
  value = aws_security_group.database.id
}

output "redis_security_group_id" {
  value = aws_security_group.redis.id
}
