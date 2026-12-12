variable "dr_ami_id" {
  description = "Optional approved Canada AMI ID. Omit to use the newest available daily Petclinic copy."
  type        = string
  default     = null

  validation {
    condition     = var.dr_ami_id == null || can(regex("^ami-[0-9a-f]+$", var.dr_ami_id))
    error_message = "Use an EC2 AMI ID for dr_ami_id."
  }
}

variable "dr_instance_type" {
  description = "EC2 instance type for the recovery Auto Scaling group."
  type        = string
  default     = "t3.micro"
}

variable "dr_max_size" {
  description = "Maximum size of the recovery Auto Scaling group."
  type        = number
  default     = 2

  validation {
    condition     = var.dr_max_size >= 1 && var.dr_max_size == floor(var.dr_max_size)
    error_message = "Set dr_max_size to a positive whole number."
  }
}

variable "dr_desired_capacity" {
  description = "Keep at zero in standby. Set after verifying the restored database login."
  type        = number
  default     = 0

  validation {
    condition = (
      var.dr_desired_capacity >= 0 &&
      var.dr_desired_capacity == floor(var.dr_desired_capacity) &&
      var.dr_desired_capacity <= var.dr_max_size &&
      (var.dr_desired_capacity == 0 || var.dr_db_instance_identifier != null)
    )
    error_message = "Set a whole number from zero to dr_max_size. Scaling above zero requires dr_db_instance_identifier."
  }
}

variable "dr_db_instance_identifier" {
  description = "Identifier of the PostgreSQL instance restored from the Canada backup. Leave unset in standby."
  type        = string
  default     = null

  validation {
    condition     = var.dr_db_instance_identifier == null || can(regex("^[a-zA-Z][a-zA-Z0-9-]*$", var.dr_db_instance_identifier))
    error_message = "Enter an RDS DB instance identifier."
  }
}

variable "dr_application_secret_arn" {
  description = "Optional existing Canada application secret ARN. Omit to create a DR-owned secret container."
  type        = string
  default     = null

  validation {
    condition = (
      var.dr_application_secret_arn == null ||
      can(regex("^arn:aws:secretsmanager:ca-central-1:[0-9]{12}:secret:.+$", var.dr_application_secret_arn))
    )
    error_message = "Use a Secrets Manager secret ARN in Canada Central."
  }
}

variable "dr_application_secret_kms_key_arn" {
  description = "Customer-managed key ARN if the existing DR application secret uses one."
  type        = string
  default     = null

  validation {
    condition = (
      var.dr_application_secret_kms_key_arn == null ||
      (var.dr_application_secret_arn != null &&
        can(regex("^arn:aws:kms:ca-central-1:[0-9]{12}:key/.+$", var.dr_application_secret_kms_key_arn))
      )
    )
    error_message = "Supply a Canada Central KMS key ARN with an existing DR application secret ARN."
  }
}

variable "dr_alb_certificate_arn" {
  description = "Optional issued Canada Central ACM certificate covering the failover hostname."
  type        = string
  default     = null

  validation {
    condition = (
      var.dr_alb_certificate_arn == null ||
      can(regex("^arn:aws:acm:ca-central-1:[0-9]{12}:certificate/.+$", var.dr_alb_certificate_arn))
    )
    error_message = "Use an ACM certificate ARN in Canada Central."
  }
}
