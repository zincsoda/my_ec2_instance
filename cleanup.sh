#!/usr/bin/env bash
# Terminates instances, deletes security group, AWS key pair, and local .pem for this project.

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config.sh
source "${SCRIPT_DIR}/config.sh"

echo "Starting cleanup process..."
echo "This will terminate instances, delete the security group, the AWS key pair, and local ${KEY_FILE}."
read -r -p "Continue? [y/N] " reply
if [[ ! "${reply}" =~ ^[yY] ]]; then
  echo "Aborted."
  exit 0
fi

echo "Looking for instances launched with key pair: ${KEY_NAME}..."
INSTANCE_IDS=$(aws ec2 describe-instances \
  --filters "Name=key-name,Values=${KEY_NAME}" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query "Reservations[*].Instances[*].InstanceId" \
  --output text)

if [[ -n "${INSTANCE_IDS}" ]]; then
  echo "Found instance(s): ${INSTANCE_IDS}"
  echo "Terminating instance(s)..."
  aws ec2 terminate-instances --instance-ids ${INSTANCE_IDS} >/dev/null

  echo "Waiting for instance(s) to fully terminate (this may take a few minutes)..."
  aws ec2 wait instance-terminated --instance-ids ${INSTANCE_IDS}
  echo "Instance(s) terminated successfully."
else
  echo "No active instances found with key pair ${KEY_NAME}."
fi

echo "Deleting Security Group: ${SG_NAME}..."
SG_ID=$(aws ec2 describe-security-groups \
  --filters "Name=group-name,Values=${SG_NAME}" \
  --query "SecurityGroups[*].GroupId" \
  --output text 2>/dev/null) || true

if [[ -n "${SG_ID}" ]]; then
  aws ec2 delete-security-group --group-id "${SG_ID}"
  echo "Security Group deleted."
else
  echo "Security Group ${SG_NAME} not found (already deleted?)."
fi

echo "Deleting AWS Key Pair: ${KEY_NAME}..."
if aws ec2 delete-key-pair --key-name "${KEY_NAME}" 2>/dev/null; then
  echo "AWS Key Pair deleted."
else
  echo "AWS Key Pair ${KEY_NAME} not found or could not be deleted."
fi

if [[ -f "${SCRIPT_DIR}/${KEY_FILE}" ]]; then
  echo "Deleting local key file: ${KEY_FILE}..."
  rm -f "${SCRIPT_DIR}/${KEY_FILE}"
  echo "Local key file deleted."
fi

echo "Cleanup complete."
