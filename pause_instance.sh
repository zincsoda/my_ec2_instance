#!/usr/bin/env bash
# Stops running EC2 instance(s) using this repo's key pair (saves compute; EBS may still charge).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config.sh
source "${SCRIPT_DIR}/config.sh"

echo "Looking for running instances to pause..."

INSTANCE_ID=$(aws ec2 describe-instances \
  --filters "Name=key-name,Values=${KEY_NAME}" "Name=instance-state-name,Values=running" \
  --query "Reservations[*].Instances[*].InstanceId" \
  --output text)

if [[ -n "${INSTANCE_ID}" ]]; then
  echo "Found running instance(s): ${INSTANCE_ID}"
  echo "Stopping instance(s) to save compute costs..."
  aws ec2 stop-instances --instance-ids ${INSTANCE_ID} >/dev/null

  echo "Waiting for instance(s) to fully stop..."
  aws ec2 wait instance-stopped --instance-ids ${INSTANCE_ID}
  echo "Instance(s) successfully paused. (Storage costs may still apply.)"
else
  echo "No running instances found with key pair ${KEY_NAME}."
fi
