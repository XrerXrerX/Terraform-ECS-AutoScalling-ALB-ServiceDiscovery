<!-- @format -->

# 🚀 ECS Autoscaling Infrastructure - App Project

## 📋 Overview

This project implements a complete **Amazon ECS (Elastic Container Service)** infrastructure with **autoscaling capabilities** for the App application. The infrastructure is built using Terraform and includes a multi-tier architecture with load balancing, service discovery, and automated scaling based on CPU utilization.

## 🏗️ Architecture

The infrastructure consists of the following components:

### 🌐 Networking Layer

- **VPC** with custom CIDR block (10.4.0.0/16)
- **Public Subnets** (2 AZs) for ALB and Bastion Host
- **Private Subnets** (2 AZs) for ECS services
- **Internet Gateway** for public internet access
- **NAT Gateway** for private subnet internet access
- **Service Discovery** for internal service communication

### 🔒 Security Layer

- **Security Groups** for each service tier:
  - SSH access (Bastion Host)
  - Web traffic (ALB)
  - Application traffic (App containers)
  - Database traffic (MySQL)
  - Admin interface (phpMyAdmin)
- **IAM Roles** for ECS task execution and task roles
- **Bastion Host** for secure SSH access to private instances

### 🐳 Container Services

- **ECS Cluster** with EC2 launch type
- **Auto Scaling Group** (1-5 instances)
- **Launch Template** with ECS-optimized AMI
- **ECS Services**:
  - **Application Service** (Syair + Nginx)
  - **MySQL Database Service**
  - **phpMyAdmin Service**

### ⚖️ Load Balancing

- **Application Load Balancer (ALB)** with HTTPS support
- **Target Groups** for application traffic
- **SSL Certificate** integration

## 📸 Deployment Proof

### ✅ Successful Infrastructure Deployment

![ALB Configuration](alb.jpg)
_Application Load Balancer successfully configured with target groups_

![Autoscaling Application](autoscaling_app.jpg)
_ECS application running with autoscaling enabled_

![Service Running](service_running.jpg)
_All ECS services running successfully_

![Target Group](target_group.jpg)
_Target group properly configured and healthy_

![Terraform Deployment](terraform.jpg)
_Terraform deployment completed successfully_

## 🛠️ Prerequisites

- **AWS CLI** configured with appropriate credentials
- **Terraform** (version >= 1.0)
- **Docker** images available in ECR or Docker Hub
- **SSL Certificate** in AWS Certificate Manager

## 📦 Required Variables

Create a `terraform.tfvars` file with the following variables:

```hcl
aws_region     = "ap-southeast-1"
aws_access_key = "YOUR_ACCESS_KEY"
aws_secret_key = "YOUR_SECRET_KEY"

project_name   = "app-project"
vpc_cidr       = "10.4.0.0/16"
azs            = ["ap-southeast-1a", "ap-southeast-1b"]
key_name       = "your-key-pair-name"

# Docker Images
image_app      = "youruser/yourimage:1.0"
image_mysql      = "mysql:8.0"
image_phpmyadmin = "phpmyadmin/phpmyadmin"
image_nginx      = "youruser/yourimage:customnginx-1.0"

# Database Configuration
db_name           = "ld_hijau"
db_user           = "ld_hijau_user"
db_password       = "your-secure-password"
db_root_password  = "your-secure-root-password"

# Tags
tags = {
  Project = "app-project"
  Env     = "dev"
}

# SSL Certificate ARN
ssl_certificate_arn = "arn:aws:acm:region:account:certificate/certificate-id"
```

## 🚀 Deployment Instructions

### 1. Initialize Terraform

```bash
terraform init
```

### 2. Plan the Deployment

```bash
terraform plan
```

### 3. Apply the Infrastructure

```bash
terraform apply
```

### 4. Verify Deployment

```bash
# Check ECS cluster status
aws ecs describe-clusters --cluster app-project-cluster

# Check ALB health
aws elbv2 describe-load-balancers --names app-project-alb

# Check autoscaling group
aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names app-project-cluster-asg
```

## 🧪 Testing Autoscaling

Use the provided test script to verify autoscaling functionality:

```bash
chmod +x test-ecs-autoscaling.sh
./test-ecs-autoscaling.sh
```

The script will:

1. Generate light load (should not trigger scaling)
2. Generate heavy load (should trigger scaling)
3. Generate sustained load (to confirm scaling works)
4. Display scaling activities and results

## 📊 Infrastructure Components

### 🔧 Modules Structure

```
modules/
├── alb/                    # Application Load Balancer
├── autoscaling/           # Auto Scaling Group
├── bastion_host/          # Bastion Host for SSH access
├── ebs_volume/            # EBS volume for MySQL
├── ecs_cluster/           # ECS Cluster
├── ecs_service_app/       # Application service (Syair + Nginx)
├── ecs_service_mysql/     # MySQL database service
├── ecs_service_phpmyadmin/ # phpMyAdmin service
├── iam_ecs_instance/      # IAM roles for ECS
├── launch_template/       # EC2 launch template
├── security_group/        # Base security group
├── sg_app/               # Application security group
├── sg_mysql/             # MySQL security group
├── sg_nginx/             # Nginx security group
├── sg_phpmyadmin/        # phpMyAdmin security group
├── sg_ssh/               # SSH security group
├── service_discovery/    # Service discovery namespace
├── subnet/               # Base subnet module
├── subnet_private/       # Private subnets
├── subnet_public/        # Public subnets
└── vpc/                  # VPC and networking
```

### 🔄 Autoscaling Configuration

- **Min Capacity**: 1 instance
- **Max Capacity**: 5 instances
- **Desired Capacity**: 1 instance
- **Scaling Policy**: CPU-based (target 70% CPU utilization)
- **Cooldown Period**: 300 seconds
- **Scale Up**: Add 1 instance when CPU > 70%
- **Scale Down**: Remove 1 instance when CPU < 30%

### 🌐 Service Discovery

Internal service communication using AWS Service Discovery:

- **MySQL**: `mysql.service.local`
- **phpMyAdmin**: `phpmyadmin.service.local`
- **Application**: `app.service.local`

## 🔍 Monitoring and Logging

### CloudWatch Metrics

- CPU utilization per service
- Memory utilization per service
- Request count and latency
- Target group health metrics

### ECS Service Logs

- Application logs via CloudWatch Logs
- Container logs for debugging
- Service discovery logs

## 🔐 Security Features

### Network Security

- All application services run in private subnets
- Public access only through ALB
- Bastion host for secure SSH access
- Security groups with minimal required access

### IAM Security

- ECS task execution role with minimal permissions
- ECS task role for application permissions
- Instance profile for ECS instances

### Data Security

- Database credentials stored as environment variables
- SSL/TLS encryption for web traffic
- Private subnets for database services

## 📈 Performance and Scalability

### Load Balancing

- Application Load Balancer distributes traffic
- Health checks ensure service availability
- SSL termination at ALB level

### Autoscaling Benefits

- **Automatic scaling** based on CPU utilization
- **Cost optimization** by scaling down during low traffic
- **High availability** with multiple instances
- **Performance consistency** under varying loads

## 🛠️ Troubleshooting

### Common Issues

1. **ECS Tasks Not Starting**

   - Check IAM roles and permissions
   - Verify security group rules
   - Check service discovery configuration

2. **Autoscaling Not Working**

   - Verify CloudWatch alarms
   - Check scaling policy configuration
   - Monitor CPU utilization metrics

3. **Database Connection Issues**
   - Verify service discovery DNS resolution
   - Check security group rules
   - Validate database credentials

### Useful Commands

```bash
# Check ECS service status
aws ecs describe-services --cluster app-project-cluster --services app-project-app-service

# Check autoscaling activities
aws application-autoscaling describe-scaling-activities --service-namespace ecs --resource-id service/app-project-cluster/app-project-app-service

# Check ALB target health
aws elbv2 describe-target-health --target-group-arn <target-group-arn>

# SSH to bastion host
ssh -i your-key.pem ec2-user@<bastion-public-ip>
```

## 🗑️ Cleanup

To destroy the infrastructure:

```bash
terraform destroy
```

**⚠️ Warning**: This will delete all resources including data volumes.

## 📞 Support

For issues or questions:

1. Check the troubleshooting section above
2. Review CloudWatch logs and metrics
3. Verify Terraform state and outputs
4. Test individual components using AWS CLI

## 📄 License

This project is for educational and demonstration purposes. Please ensure compliance with AWS usage policies and security best practices.

---

**🎉 Congratulations!** Your ECS autoscaling infrastructure is now deployed and ready to handle dynamic workloads with automatic scaling capabilities.
