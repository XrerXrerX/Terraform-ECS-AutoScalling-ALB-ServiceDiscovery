output "id" {
  value = aws_security_group.this.id
}

output "sg_id" {
  description = "Security group ID"
  value       = aws_security_group.this.id
}
