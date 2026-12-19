variable "name" {
  description = "Service name; also used for the ECR repository, cluster and log group"
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,24}$", var.name))
    error_message = "Use 3-25 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "image_tag" {
  description = "Image tag to run, normally the Git commit SHA set by CI"
  type        = string
}

variable "container_port" {
  type    = number
  default = 8000
}

variable "health_check_path" {
  type    = string
  default = "/health"
}

variable "cpu" {
  description = "Fargate CPU units (256 = 0.25 vCPU)"
  type        = number
  default     = 256
}

variable "memory" {
  description = "Fargate memory in MiB"
  type        = number
  default     = 512
}

variable "min_tasks" {
  type    = number
  default = 1
}

variable "max_tasks" {
  type    = number
  default = 3

  validation {
    condition     = var.max_tasks >= 1 && var.max_tasks <= 20
    error_message = "max_tasks must be between 1 and 20."
  }
}

variable "environment" {
  description = "Plain (non-secret) environment variables for the container"
  type        = map(string)
  default     = {}
}

variable "secret_names" {
  description = "Secrets Manager entries to create and inject as environment variables (values are set outside Terraform)"
  type        = list(string)
  default     = []
}

variable "certificate_arn" {
  description = "ACM certificate for HTTPS; when null the load balancer serves plain HTTP (dev only)"
  type        = string
  default     = null
}

variable "log_retention_days" {
  type    = number
  default = 30
}

variable "alarm_email" {
  description = "Optional email address subscribed to alarm notifications"
  type        = string
  default     = null
}

variable "latency_p95_threshold_seconds" {
  type    = number
  default = 1.5
}

variable "allow_destroy" {
  description = "Let `terraform destroy` remove the registry, secrets and load balancer without manual steps (dev only)"
  type        = bool
  default     = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
