output "vpc_id" {
  value = module.vpc.id
}

output "subnet_ids" {
  value = module.subnet_public.ids
}

output "ecs_cluster_id" {
  value = module.ecs_cluster.id
}

output "app_service_name" {
  value = module.ecs_service_app.service_name
}

output "mysql_service_name" {
  value = module.ecs_service_mysql.service_name
}

output "phpmyadmin_service_name" {
  value = module.ecs_service_phpmyadmin.service_name
}

# output "nginx_service_name" {
#   value = module.ecs_service_nginx.service_name
# }



output "subnet_public_ids" {
  value = module.subnet_public.ids
}

output "subnet_private_ids" {
  value = module.subnet_private.ids
}

output "nat_gateway_id" {
  value = module.subnet_public.nat_gateway_id
}

output "alb_dns_name" {
  value = module.alb.alb_dns_name
}

# output "alb_target_group_arn" {
#   value = module.alb.target_group_nginx_arn
# }

# ─────────────────────────────────────────────────────────────
# BASTION HOST OUTPUTS
# ─────────────────────────────────────────────────────────────
output "bastion_public_ip" {
  description = "Public IP address of the bastion host"
  value       = module.bastion_host.bastion_public_ip
}

output "bastion_private_ip" {
  description = "Private IP address of the bastion host"
  value       = module.bastion_host.bastion_private_ip
}
