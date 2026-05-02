#!/usr/bin/env bash
# One-line summary of EC2 / security group / key status.

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config.sh
source "${SCRIPT_DIR}/config.sh"

echo "Gathering resource status..."

INSTANCE_INFO=$(aws ec2 describe-instances \
  --filters "Name=key-name,Values=${KEY_NAME}" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query "Reservations[*].Instances[*].[InstanceId, State.Name]" \
  --output text 2>/dev/null | tr '\t' ' ' | paste -sd ", " -)

SG_ID=$(aws ec2 describe-security-groups \
  --filters "Name=group-name,Values=${SG_NAME}" \
  --query "SecurityGroups[*].GroupId" \
  --output text 2>/dev/null)

KEY_EXISTS=$(aws ec2 describe-key-pairs \
  --filters "Name=key-name,Values=${KEY_NAME}" \
  --query "KeyPairs[*].KeyName" \
  --output text 2>/dev/null)

[[ -z "${INSTANCE_INFO}" ]] && INSTANCE_INFO="None active"
[[ -z "${SG_ID}" ]] && SG_ID="Not found"
if [[ -z "${KEY_EXISTS}" ]]; then
  KEY_STATUS="Not found"
else
  KEY_STATUS="Exists in AWS"
fi
if [[ -f "${SCRIPT_DIR}/${KEY_FILE}" ]]; then
  FILE_STATUS="Exists locally"
else
  FILE_STATUS="Not found"
fi

echo ""
echo "======================================"
echo "        AWS Resource Summary          "
echo "======================================"
echo " EC2 Instance(s) : ${INSTANCE_INFO}"
echo " Security Group  : ${SG_ID}"
echo " AWS Key Pair    : ${KEY_STATUS}"
echo " Local Key File  : ${FILE_STATUS}"
echo "======================================"
