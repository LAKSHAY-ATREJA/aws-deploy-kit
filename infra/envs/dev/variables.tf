variable "region" {
  type    = string
  default = "ap-southeast-2"
}

variable "image_tag" {
  description = "Container image tag (Git SHA); CI passes -var image_tag=$GITHUB_SHA"
  type        = string
}

variable "enable_nat" {
  type    = bool
  default = false
}

variable "alarm_email" {
  type    = string
  default = null
}
