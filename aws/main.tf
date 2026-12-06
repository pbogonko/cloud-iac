module "network" {
  source             = "./modules/network"
  name               = var.project_name
  vpc_cidr           = "10.0.0.0/16"
  availability_zones = ["eu-north-1a", "eu-north-1b"]
  tags               = var.tags
}

module "security_groups" {
  source = "./modules/security group"
  name   = var.project_name
  vpc_id = module.network.vpc_id
  tags   = var.tags
}

module "ecr" {
  source       = "./modules/ecr"
  project_name = var.project_name
  tags         = var.tags
}

module "alb" {
  source             = "./modules/alb"
  name               = var.project_name
  vpc_id             = module.network.vpc_id
  public_subnet_ids  = module.network.public_subnet_ids
  frontend_alb_sg_id = module.security_groups.frontend_alb_security_group_id
  internal_alb_sg_id = module.security_groups.backend_alb_security_group_id
  app_subnet_ids     = module.network.app_subnet_ids
  tags               = var.tags
}

module "rds" {
  source                     = "./modules/rds"
  name                       = var.project_name
  database_subnet_ids        = module.network.database_subnet_ids
  database_security_group_id = module.security_groups.database_security_group_id
  db_username                = var.db_username
  db_password                = var.db_password
  tags                       = var.tags
}

module "redis" {
  source                  = "./modules/redis"
  name                    = var.project_name
  redis_subnet_ids        = module.network.redis_subnet_ids
  redis_security_group_id = module.security_groups.redis_security_group_id
  tags                    = var.tags
}

module "ecs" {
  source                     = "./modules/ecs"
  name                       = var.project_name
  aws_region                 = var.aws_region
  app_subnet_ids             = module.network.app_subnet_ids
  frontend_security_group_id = module.security_groups.frontend_security_group_id
  backend_security_group_id  = module.security_groups.backend_security_group_id
  frontend_target_group_arn  = module.alb.frontend_target_group_arn
  backend_target_group_arn   = module.alb.backend_target_group_arn
  frontend_image             = var.frontend_image
  backend_image              = var.backend_image
  frontend_desired_count     = var.frontend_desired_count
  backend_desired_count      = var.backend_desired_count
  database_host              = module.rds.database_endpoint
  redis_host                 = module.redis.redis_endpoint
  backend_url                = "http://${module.alb.backend_dns_name}:3000"
  db_username                = var.db_username
  db_password                = var.db_password
  tags                       = var.tags
}

module "oidc" {
  source                = "./modules/oidc"
  git_repository        = var.git_repository
  branch                = var.branch
  project_name          = var.project_name
  state_bucket_name     = var.state_bucket_name
  state_lock_table_name = var.state_lock_table_name
}

output "frontend_url" {
  description = "Public URL for the React frontend."
  value       = "http://${module.alb.frontend_dns_name}"
}

output "backend_url" {
  description = "Private backend load balancer URL."
  value       = "http://${module.alb.backend_dns_name}"
}

output "database_endpoint" {
  description = "Private PostgreSQL endpoint."
  value       = module.rds.database_endpoint
  sensitive   = true
}

output "redis_endpoint" {
  description = "Private Redis endpoint."
  value       = module.redis.redis_endpoint
}

output "frontend_ecr_repository_url" {
  description = "ECR repository URL for the frontend image."
  value       = module.ecr.frontend_repository_url
}

output "backend_ecr_repository_url" {
  description = "ECR repository URL for the backend image."
  value       = module.ecr.backend_repository_url
}

output "ecs_cluster_name" {
  description = "ECS cluster name."
  value       = module.ecs.cluster_name
}

output "frontend_service_name" {
  description = "ECS frontend service name."
  value       = module.ecs.frontend_service_name
}

output "backend_service_name" {
  description = "ECS backend service name."
  value       = module.ecs.backend_service_name
}
