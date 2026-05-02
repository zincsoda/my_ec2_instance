#!/usr/bin/env bash
# Starts a stopped instance for this key pair and prints the new public IP.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config.sh
source "${SCRIPT_DIR}/config.sh"

echo "Looking for paused (stopped) instances..."

INSTANCE_ID=$(aws ec2 describe-instances \
  --filters "Name=key-name,Values=${KEY_NAME}" "Name=instance-state-name,Values=stopped" \
  --query "Reservations[*].Instances[*].InstanceId" \
  --output text)

# If multiple instances are returned, use the first
INSTANCE_ID=$(echo "${INSTANCE_ID}" | awk '{print $1}')

if [[ -n "${INSTANCE_ID}" ]]; then
  echo "Found stopped instance: ${INSTANCE_ID}"
  echo "Starting the instance..."

  aws ec2 start-instances --instance-ids "${INSTANCE_ID}" >/dev/null

  echo "Waiting for the instance to boot up (this takes about 30-60 seconds)..."
  aws ec2 wait instance-running --instance-ids "${INSTANCE_ID}"

  PUBLIC_IP=$(aws ec2 describe-instances \
    --instance-ids "${INSTANCE_ID}" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

  echo "=========================================="
  echo "             INSTANCE RESUMED!            "
  echo "=========================================="
  echo "Instance ID : ${INSTANCE_ID}"
  echo "New IP      : ${PUBLIC_IP}"
  echo ""
  echo "You can now connect to your instance using:"
  echo "ssh -i ${KEY_FILE} ec2-user@${PUBLIC_IP}"
  echo "Or: ./connect.sh"
  echo "=========================================="
else
  echo "No stopped instances found with key pair ${KEY_NAME}."
  echo "Check status with ./summarize_resources.sh"
fi
