output "dr_alb" {
  description = "Canada load balancer DNS name and canonical hosted zone ID for the Route 53 alias."
  value = {
    dns_name          = module.alb.dns_name
    canonical_zone_id = module.alb.zone_id
    target_group_arn  = module.alb.target_group_arn
  }
}

output "dr_asg_name" {
  value = module.asg.petclinic_app_asg_name
}

output "dr_ami_id" {
  value = data.aws_ami.dr.id
}

output "dr_database_subnet_group" {
  value = aws_db_subnet_group.dr.name
}

output "dr_database_security_group_id" {
  value = aws_security_group.database.id
}

output "dr_application_subnet_ids" {
  value = values(aws_subnet.app)[*].id
}

output "dr_application_security_group_id" {
  value = module.security_groups.petclinic_sg
}

output "dr_application_secret_arn" {
  value = local.application_secret_arn
}

output "dr_database_endpoint" {
  value = local.database_address
}
