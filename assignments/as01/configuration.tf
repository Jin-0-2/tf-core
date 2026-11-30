terraform {
  required_version = ">= 1.17.0"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      #version = "= 6.0.0"
      version = "~> 6.0"
      #version = ">= 7.0.0"
    }
  }
}

provider "aws" {
  region = "ap-northeast-2"

  default_tags {
    tags = {
      Organization = local.org
      Project      = local.project
      ManagedBy    = "Terraform"
    }
  }
}

locals {
  org     = "tf-core"
  project = "as01"

  namespace = local.project

  vpc = {
    name       = "main"
    cidr_block = "10.0.0.0/16"
  }

  sg = {
    name        = "web"
    description = "as01 web security group"
  }
}

resource "aws_vpc" "main" {
  cidr_block = local.vpc.cidr_block

  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${local.namespace}-vpc-${local.vpc.name}"
  }
}

resource "aws_security_group" "web" {
  name        = "${local.namespace}-sg-${local.sg.name}"
  description = local.sg.description
  vpc_id      = aws_vpc.main.id

  tags = {
    Name    = "as01-sg-web"
    Role    = "web"
    Project = "as01-web"
  }


}


output "vpc_id" {
  value = aws_vpc.main.id
}

output "vpc_cidr_block" {
  value = aws_vpc.main.cidr_block
}

output "sg_id" {
  value = aws_security_group.web.id
}

output "sg_name" {
  value = aws_security_group.web.name
}

output "sg_vpc_id" {
  value = aws_security_group.web.vpc_id
}