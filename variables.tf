variable "aws_region" {}
variable "aws_access_key" {}
variable "aws_secret_key" {}
variable "project_name" {}
variable "vpc_cidr" {}
variable "azs" {
  type = list(string)
}

variable "image_app" {}
variable "image_mysql" {}
variable "image_phpmyadmin" {}
variable "image_nginx" {}

variable "db_name" {}
variable "db_user" {}
variable "db_password" {}
variable "db_root_password" {}

variable "tags" {
  type = map(string)
}

variable "key_name" {}

variable "ssl_certificate_arn" {
  description = "ARN of the SSL certificate for HTTPS listener"
  type        = string
}

