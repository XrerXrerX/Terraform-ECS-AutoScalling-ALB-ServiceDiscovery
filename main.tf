
# ─────────────────────────────────────────────────────────────
# NETWORKING: VPC + SUBNET + IGW
# ─────────────────────────────────────────────────────────────
module "vpc" {
  source     = "./modules/vpc"
  name       = var.project_name
  cidr_block = var.vpc_cidr
  tags       = var.tags
}

module "service_discovery" {
  source      = "./modules/service_discovery"
  namespace   = "service.local"
  description = "Internal service discovery for ECS"
  vpc_id      = module.vpc.id
}


module "subnet_public" {
  source         = "./modules/subnet_public"
  name           = "${var.project_name}-subnet"
  vpc_id         = module.vpc.id
  igw_id         = module.vpc.igw_id
  vpc_cidr_block = var.vpc_cidr
  azs            = var.azs
  tags           = var.tags
}

module "subnet_private" {
  source             = "./modules/subnet_private"
  name               = "${var.project_name}-private-subnet"
  vpc_id             = module.vpc.id
  vpc_cidr_block     = var.vpc_cidr
  azs                = var.azs
nat_gateway_id = module.subnet_public.nat_gateway_id
  public             = false
  tags               = var.tags
}

# ─────────────────────────────────────────────────────────────
# EBS VOLUME FOR MYSQL
# ─────────────────────────────────────────────────────────────
module "ebs_volume" {
  source      = "./modules/ebs_volume"
  az          = var.azs[0]
  volume_size = 10
  tags        = var.tags
}

# ─────────────────────────────────────────────────────────────
# IAM ECS INSTANCE ROLE
# ─────────────────────────────────────────────────────────────
module "iam_ecs_instance" {
  source       = "./modules/iam_ecs_instance"
  cluster_name = "${var.project_name}-cluster"
}

# ─────────────────────────────────────────────────────────────
# LAUNCH TEMPLATE + AUTO SCALING GROUP
# ─────────────────────────────────────────────────────────────
module "launch_template" {
  source               = "./modules/launch_template"
  cluster_name         = "${var.project_name}-cluster"
  instance_type        = "t3.medium"
  key_name             = var.key_name
  security_group_ids   = [module.sg_ssh.sg_id]
  instance_profile_name = module.iam_ecs_instance.instance_profile_name
  tags                 = var.tags
}

module "autoscaling" {
  source             = "./modules/autoscaling"
  cluster_name       = "${var.project_name}-cluster"
  launch_template_id = module.launch_template.id
  subnet_ids         = module.subnet_private.ids

  min_size           = 1
  max_size           = 5  # Restored to 5 as requested
  desired_capacity   = 1  # Keep at 1 for efficiency
}

# ─────────────────────────────────────────────────────────────
# ECS CLUSTER
# ─────────────────────────────────────────────────────────────
module "ecs_cluster" {
  source = "./modules/ecs_cluster"
  name   = "${var.project_name}-cluster"
  autoscaling_group_arn = module.autoscaling.arn
}

# ─────────────────────────────────────────────────────────────
# BASTION HOST - SECURE ACCESS TO PRIVATE INSTANCES
# ─────────────────────────────────────────────────────────────
module "bastion_host" {
  source              = "./modules/bastion_host"
  name                = var.project_name
  vpc_id              = module.vpc.id
  subnet_id           = module.subnet_public.ids[0]
  key_name            = var.key_name
  allowed_cidr_blocks = ["your-ip/32"]
  tags                = var.tags
}

# ─────────────────────────────────────────────────────────────
# SECURITY GROUPS
# ─────────────────────────────────────────────────────────────
module "sg_ssh" {
  source                    = "./modules/sg_ssh"
  project_name              = "yourproject"
  vpc_id                    = module.vpc.id
  bastion_security_group_ids = [module.bastion_host.bastion_security_group_id]
  tags                      = var.tags
}

module "sg_nginx" {
  source       = "./modules/sg_nginx"
  project_name = "yourproject"
  vpc_id       = module.vpc.id
  tags         = var.tags
}

module "sg_app" {
  source       = "./modules/sg_app"
  project_name = "yourproject"
  vpc_id       = module.vpc.id
  nginx_sg_ids = [module.sg_nginx.sg_id]
  tags         = var.tags
}

module "sg_phpmyadmin" {
  source       = "./modules/sg_phpmyadmin"
  project_name = "yourproject"
  vpc_id       = module.vpc.id
  nginx_sg_ids = [module.sg_nginx.sg_id, module.sg_app.sg_id]
  tags         = var.tags
}

module "sg_mysql" {
  source             = "./modules/sg_mysql"
  project_name       = "yourproject"
  vpc_id             = module.vpc.id
  app_sg_ids         = [module.sg_app.sg_id]
  phpmyadmin_sg_ids  = [module.sg_phpmyadmin.sg_id]
  tags               = var.tags
}

# ─────────────────────────────────────────────────────────────
# ALB (LOAD BALANCER UNTUK NGINX)
# ─────────────────────────────────────────────────────────────
module "alb" {
  source              = "./modules/alb"
  name                = var.project_name
  vpc_id              = module.vpc.id
  public_subnet_ids  = module.subnet_public.ids
  # public_subnet_ids   = module.subnet.ids
  security_group_id   = module.sg_nginx.sg_id
  ssl_certificate_arn = var.ssl_certificate_arn
  tags                = var.tags
}

# ───────────────────────────────────────────────────────────── 
# ECS SERVICES (APP, MYSQL, PMA, NGINX)
# ─────────────────────────────────────────────────────────────
module "ecs_service_app" {
  source               = "./modules/ecs_service_app"
  image_app          = var.image_app
  image_nginx          = var.image_nginx
  cluster_id           = module.ecs_cluster.name
  subnet_ids         = module.subnet_private.ids
  # subnet_ids           = module.subnet.ids
  security_group_id    = module.sg_app.sg_id
  execution_role_arn   = module.iam_ecs_instance.ecs_task_execution_role_arn
  task_role_arn        = module.iam_ecs_instance.ecs_task_role_arn
  db_host              = "mysql.service.local"
  db_name              = var.db_name
  db_user              = var.db_user
  db_password          = var.db_password
  service_registry_arn = module.service_discovery.nginx_registry_arn
  target_group_arn     = module.alb.app_target_group_arn
}

module "ecs_service_mysql" {
  source                = "./modules/ecs_service_mysql"
  image                 = var.image_mysql
  cluster_id            = module.ecs_cluster.name
  # subnet_ids            = module.subnet.ids
  subnet_ids         = module.subnet_private.ids
  security_group_id     = module.sg_mysql.sg_id
  execution_role_arn    = module.iam_ecs_instance.ecs_task_execution_role_arn
  task_role_arn         = module.iam_ecs_instance.ecs_task_role_arn
  db_name               = var.db_name
  db_user               = var.db_user
  db_password           = var.db_password
  db_root_password      = var.db_root_password
  service_registry_arn  = module.service_discovery.mysql_registry_arn
}

module "ecs_service_phpmyadmin" {
  source                = "./modules/ecs_service_phpmyadmin"
  image_phpmyadmin      = var.image_phpmyadmin  
  cluster_id            = module.ecs_cluster.name
  # subnet_ids            = module.subnet.ids
  subnet_ids         = module.subnet_private.ids
  security_group_id     = module.sg_phpmyadmin.sg_id
  execution_role_arn    = module.iam_ecs_instance.ecs_task_execution_role_arn
  task_role_arn         = module.iam_ecs_instance.ecs_task_role_arn
  mysql_host            = "mysql.service.local"
  mysql_root_password   = var.db_root_password
  service_registry_arn  = module.service_discovery.phpmyadmin_registry_arn
  # target_group_arn      = module.alb.phpmyadmin_target_group_arn
}
