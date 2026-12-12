variable "aws_account_id" {
  type = string
}

variable "petclinic_ami_name" {
  type    = string
  default = null
}

variable "ami_id" {
  description = "Optional preselected AMI ID. Fall back to the name lookup when unset."
  type        = string
  default     = null

  validation {
    condition     = var.ami_id != null || var.petclinic_ami_name != null
    error_message = "Set either ami_id or petclinic_ami_name."
  }
}

variable "asg_name" {
  type    = string
  default = "petclinic_app_asg"
}

variable "instance_tags" {
  description = "Extra ASG tags to propagate to instances and apply to their EBS volumes."
  type        = map(string)
  default     = {}
}

variable "use_default_launch_template_version" {
  description = "Use the Terraform-managed default launch template version for future launches."
  type        = bool
  default     = false
}

variable "instance_type" {
  type = string
}

variable "petclinic_sg" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "target_group_arns" {
  type = set(string)
}

variable "desired_capacity" {
  type    = number
  default = 1
}

variable "max_size" {
  type    = number
  default = 2
}

variable "min_size" {
  type    = number
  default = 1
}

variable "aws_region" {
  type = string
}

variable "database_secret_arn" {
  type = string
}

variable "database_secret_kms_key_arn" {
  description = "Optional customer-managed KMS key for the application database secret."
  type        = string
  default     = null
}

variable "database_jdbc_url" {
  type = string
}

variable "release_bucket_name" {
  type    = string
  default = null
}

variable "release_artifact_prefix" {
  type    = string
  default = "petclinic/"
}
