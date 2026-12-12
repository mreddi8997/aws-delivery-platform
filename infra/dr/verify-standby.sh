#!/usr/bin/env bash
set -euo pipefail

# Backticks delimit numeric literals in JMESPath.
# shellcheck disable=SC2016
counts="$(aws autoscaling describe-auto-scaling-groups \
  --region ca-central-1 \
  --auto-scaling-group-names petclinic-dr-asg \
  --query '[length(AutoScalingGroups), length(AutoScalingGroups[?MinSize != `0` || DesiredCapacity != `0` || length(Instances) != `0`])]' \
  --output text)"
read -r group_count nonstandby_count <<< "$counts"

if [[ "$nonstandby_count" != 0 || ( "$group_count" != 0 && "$group_count" != 1 ) ]]; then
  echo "::error::Standby deployment requires zero capacity and no instances in petclinic-dr-asg."
  exit 1
fi

if [[ "${1:-}" == "--require-present" && "$group_count" != 1 ]]; then
  echo "::error::The Canada standby ASG was not found after Terraform apply."
  exit 1
fi
