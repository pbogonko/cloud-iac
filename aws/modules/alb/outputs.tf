output "frontend_dns_name" {
  value = aws_lb.frontend.dns_name
}

output "backend_dns_name" {
  value = aws_lb.backend.dns_name
}

output "frontend_target_group_arn" {
  value = aws_lb_target_group.frontend.arn
}

output "backend_target_group_arn" {
  value = aws_lb_target_group.backend.arn
}

output "frontend_listener_arn" {
  value = aws_lb_listener.frontend.arn
}

output "backend_listener_arn" {
  value = aws_lb_listener.backend.arn
}
