variable "az" {
  description = "Availability zone where the volume will be created"
  type        = string
}

variable "volume_size" {
  description = "Size of the volume in GiB"
  type        = number
}

variable "tags" {
  type    = map(string)
  default = {}
}
