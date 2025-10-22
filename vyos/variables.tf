variable "region" {
  description = "The AWS region to deploy to."
  type        = string
  default     = "ap-northeast-1"
}

variable "vyos_instance_type" {
  description = "VyOS instance type"
  type        = string
  default     = "t3.small"
}

variable "vyos_volume_size" {
  description = "VyOS volume size"
  type        = number
  default     = 20
}

variable "vpc_id" {
  description = "VPC ID where VyOS will be deployed"
  type        = string
}

variable "public_subnet_id" {
  description = "Public subnet ID for VyOS instance"
  type        = string
}

variable "security_group_ids" {
  description = "List of security group IDs to attach to VyOS instance"
  type        = list(string)
  default     = []
}

variable "iam_instance_profile_name" {
  description = "IAM instance profile name for VyOS (optional)"
  type        = string
  default     = null
}