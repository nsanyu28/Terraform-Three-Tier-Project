# Availability Zones used by every tier (first N AZs, N = number of public subnets)
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, length(var.public_subnet_cidrs))
}

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true # required for RDS endpoints and instance DNS names

  tags = {
    Name = "${var.project_name}-vpc"
  }
}
