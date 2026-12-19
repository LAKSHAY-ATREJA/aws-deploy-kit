terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.60"
    }
  }

  // Remote state in the bucket created by infra/bootstrap. Values are passed
  // at init time: terraform init -backend-config=backend.hcl
  backend "s3" {}
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "invoice-agent"
      Environment = "dev"
      ManagedBy   = "terraform"
    }
  }
}

module "network" {
  source     = "../../modules/network"
  name       = "invoice-agent-dev"
  region     = var.region
  cidr_block = "10.20.0.0/16"
  // Dev skips the NAT gateway (about USD 35/month) and reaches AWS services
  // through VPC endpoints. Turn it on if the app needs the LLM API.
  enable_nat = var.enable_nat
}

module "service" {
  source             = "../../modules/service"
  name               = "invoice-agent-dev"
  vpc_id             = module.network.vpc_id
  public_subnet_ids  = module.network.public_subnet_ids
  private_subnet_ids = module.network.private_subnet_ids
  image_tag          = var.image_tag
  container_port     = 8000
  health_check_path  = "/health"
  cpu                = 256
  memory             = 512
  min_tasks          = 1
  max_tasks          = 2
  log_retention_days = 14
  alarm_email        = var.alarm_email
  allow_destroy      = true

  environment = {
    INVOICE_DB = "/tmp/invoices.db"
  }

  secret_names = ["ANTHROPIC_API_KEY"]
}

output "url" {
  value = module.service.url
}

output "ecr_repository_url" {
  value = module.service.ecr_repository_url
}

output "cluster_name" {
  value = module.service.cluster_name
}

output "service_name" {
  value = module.service.service_name
}
