data "aws_ami" "petclinic_lab" {
  count       = var.ami_id == null ? 1 : 0
  most_recent = true
  owners      = [var.aws_account_id]

  filter {
    name   = "name"
    values = [var.petclinic_ami_name]
  }
}

locals {
  cloud_config = {
    write_files = [
      {
        path        = "/etc/petclinic/database.json"
        permissions = "0600"
        content = jsonencode({
          region     = var.aws_region
          secret_arn = var.database_secret_arn
          jdbc_url   = var.database_jdbc_url
        })
      },
      {
        path        = "/usr/local/lib/petclinic-db-env.py"
        permissions = "0644"
        content     = file("${path.module}/petclinic-db-env.py")
      },
      {
        path        = "/usr/local/lib/petclinic-bootstrap.sh"
        permissions = "0755"
        content     = file("${path.module}/petclinic-bootstrap.sh")
      },
      {
        path        = "/etc/petclinic/release.json"
        permissions = "0644"
        content = jsonencode({
          bucket          = var.release_bucket_name
          prefix          = var.release_artifact_prefix
          region          = var.aws_region
          artifact_key    = null
          artifact_sha256 = null
        })
      },
      {
        path        = "/etc/systemd/system/petclinic.service.d/50-database.conf"
        permissions = "0644"
        content     = <<-EOT
          [Service]
          EnvironmentFile=-/run/petclinic-db/database.env
          ExecStartPre=+/usr/bin/python3 /usr/local/lib/petclinic-db-env.py
          Restart=on-failure
          RestartSec=15s
        EOT
      }
    ]
    runcmd = [
      ["/usr/local/lib/petclinic-bootstrap.sh"]
    ]
  }
}

resource "aws_launch_template" "petclinic_app" {
  name_prefix            = "petclinic-app-"
  image_id               = var.ami_id == null ? data.aws_ami.petclinic_lab[0].id : var.ami_id
  instance_type          = var.instance_type
  vpc_security_group_ids = [var.petclinic_sg]
  user_data              = base64encode("#cloud-config\n${jsonencode(local.cloud_config)}")
  update_default_version = true

  iam_instance_profile {
    name = aws_iam_instance_profile.petclinic.name
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  dynamic "tag_specifications" {
    for_each = length(var.instance_tags) == 0 ? [] : [var.instance_tags]

    content {
      resource_type = "volume"
      tags          = tag_specifications.value
    }
  }
}

resource "aws_autoscaling_group" "petclinic_app_asg" {
  name                      = var.asg_name
  desired_capacity          = var.desired_capacity
  max_size                  = var.max_size
  min_size                  = var.min_size
  vpc_zone_identifier       = var.subnet_ids
  target_group_arns         = var.target_group_arns
  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.petclinic_app.id
    version = var.use_default_launch_template_version ? "$Default" : aws_launch_template.petclinic_app.default_version
  }

  lifecycle {
    # Preserve the numbered version selected by the primary release pipeline.
    ignore_changes = [launch_template[0].version]
  }

  dynamic "tag" {
    for_each = merge({ Name = "petclinic_app_instance" }, var.instance_tags)

    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  depends_on = [
    aws_iam_role_policy.petclinic,
    aws_iam_role_policy_attachment.ssm
  ]
}

output "petclinic_app_asg_name" {
  value = aws_autoscaling_group.petclinic_app_asg.name
}

output "launch_template_arn" {
  value = aws_launch_template.petclinic_app.arn
}

output "app_role_arn" {
  value = aws_iam_role.petclinic.arn
}
