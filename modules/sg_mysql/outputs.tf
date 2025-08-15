output "sg_id" {
  description = "ID of the mysql security group"
  value       = module.security_group.sg_id
}

output "id" {
  description = "ID of the mysql security group (alias)"
  value       = module.security_group.id
}
