variable "cluster_name" {
  type = string
}

variable "launch_template_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "min_size" {
  default = 2
}

variable "max_size" {
  default = 3
}

variable "desired_capacity" {
  default = 2
}
