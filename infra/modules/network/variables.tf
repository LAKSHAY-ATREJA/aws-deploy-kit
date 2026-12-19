variable "name" {
  description = "Prefix for resource names"
  type        = string
}

variable "region" {
  description = "AWS region, used for VPC endpoint service names"
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR; public subnets use x.x.0.0/24 and x.x.1.0/24, private x.x.10.0/24 and x.x.11.0/24"
  type        = string
  default     = "10.20.0.0/16"
}

variable "enable_nat" {
  description = "Create a NAT gateway for outbound internet from private subnets (needed if the app calls external APIs)"
  type        = bool
  default     = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
