# ---------------- General ----------------
variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "Named AWS CLI profile to use (null = default credential chain)"
  type        = string
  default     = null
}

variable "project_name" {
  description = "Prefix for resource names (keep it short: ALB/target-group names max 32 chars)"
  type        = string
  default     = "three-tier"
}

variable "environment" {
  description = "Environment tag"
  type        = string
  default     = "dev"
}

# ---------------- Network ----------------
variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

# One entry per AZ. All three lists must have the same length (2 = two AZs).
variable "public_subnet_cidrs" {
  description = "Public subnets (presentation tier)"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "app_subnet_cidrs" {
  description = "Private subnets (application tier)"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "db_subnet_cidrs" {
  description = "Private subnets (database tier)"
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24"]
}

# ---------------- Compute ----------------
variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "key_name" {
  description = "Existing EC2 key pair name for SSH (null = no key pair)"
  type        = string
  default     = null
}

variable "ssh_allowed_cidr" {
  description = "Your public IP as CIDR, e.g. 203.0.113.10/32. Empty string = no SSH rule at all."
  type        = string
  default     = ""
}

variable "web_min_size" {
  type    = number
  default = 2
}

variable "web_desired_capacity" {
  type    = number
  default = 2
}

variable "web_max_size" {
  type    = number
  default = 4
}

variable "app_min_size" {
  type    = number
  default = 2
}

variable "app_desired_capacity" {
  type    = number
  default = 2
}

variable "app_max_size" {
  type    = number
  default = 4
}

# ---------------- Load balancer ----------------
variable "certificate_arn" {
  description = "ACM certificate ARN. If set: HTTPS listener on 443 + HTTP->HTTPS redirect. If empty: HTTP only."
  type        = string
  default     = ""
}

# ---------------- Database ----------------
variable "db_engine_version" {
  type    = string
  default = "8.0"
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "db_allocated_storage" {
  description = "Storage in GiB"
  type        = number
  default     = 20
}

variable "db_name" {
  type    = string
  default = "appdb"
}

variable "db_username" {
  type    = string
  default = "admin"
}

variable "db_multi_az" {
  description = "Standby replica in another AZ (high availability)"
  type        = bool
  default     = true
}

variable "db_skip_final_snapshot" {
  description = "true = no snapshot on destroy (fine for labs). Set false for real data."
  type        = bool
  default     = true
}

variable "db_deletion_protection" {
  type    = bool
  default = false
}
