variable "image_phpmyadmin" {
  description = "Docker image for PHPMyAdmin"
  type        = string
}

variable "cluster_id" {
  description = "ECS cluster ID"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs"
  type        = list(string)
}

variable "security_group_id" {
  description = "Security group for PHPMyAdmin container"
  type        = string
}

variable "execution_role_arn" {
  description = "ECS task execution role ARN"
  type        = string
}

variable "task_role_arn" {
  description = "ECS task role ARN"
  type        = string
}

variable "mysql_host" {
  description = "MySQL hostname"
  type        = string
}

variable "mysql_root_password" {
  description = "MySQL root password"
  type        = string
}

variable "service_registry_arn" {
  description = "Service discovery registry ARN"
  type        = string
}

# variable "target_group_arn" {
#   description = "Target group ARN for load balancer"
#   type        = string
# }