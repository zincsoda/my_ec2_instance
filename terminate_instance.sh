#!/usr/bin/env bash
# Terminates EC2 instance(s) launched with this repo's key pair (does not delete SG or key).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config.sh
source "${SCRIPT_DIR}/config.sh"

INSTANCE_IDS=$(aws ec2 describe-instances \
  --filters "Name=key-name,Values=${KEY_NAME}" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query "Reservations[*].Instances[*].InstanceId" \
  --output text)

if [[ -z "${INSTANCE_IDS}" ]]; then
  echo "No instances found for key pair ${KEY_NAME}."
  exit 0
fi

echo "The following instance(s) will be terminated: ${INSTANCE_IDS}"
read -r -p "Continue? [y/N] " reply
if [[ ! "${reply}" =~ ^[yY] ]]; then
  echo "Aborted."
  exit 0
fi

echo "Terminating..."
aws ec2 terminate-instances --instance-ids ${INSTANCE_IDS} >/dev/null

echo "Waiting for instance(s) to fully terminate (this may take a few minutes)..."
aws ec2 wait instance-terminated --instance-ids ${INSTANCE_IDS}
echo "Terminated: ${INSTANCE_IDS}"
