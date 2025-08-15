aws_region     = "ap-southeast-1"
aws_access_key = "your-access-key"
aws_secret_key = "your-secret-key"

project_name   = "yourproject"
vpc_cidr       = "10.4.0.0/16"
azs            = ["ap-southeast-1a", "ap-southeast-1b"]
key_name = "your-key-name"

image_app      = "youruser/yourimage:1.0" # custom app image      
image_mysql      = "mysql:8.0"
image_phpmyadmin = "phpmyadmin/phpmyadmin"
image_nginx      = "youruser/yourimage:customnginx-1.0" # custom nginx image

db_name           = "yourdb"
db_user           = "youruser"
db_password       = "secret"
db_root_password  = "secret"

tags = {
  Project = "yourproject"
  Env     = "dev"
}

# Replace this with your actual SSL certificate ARN from AWS Certificate Manager
ssl_certificate_arn = "arn:aws:acm:ap-southeast-1:your-account-id:certificate/your-certificate-id"