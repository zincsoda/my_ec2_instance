#!/usr/bin/env bash
# Lists EC2 instances, security group, key pair, and local .pem for this project.

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config.sh
source "${SCRIPT_DIR}/config.sh"

echo "=================================================="
echo "       EC2 helper — resource inventory            "
echo "=================================================="

echo -e "\n---> 1. EC2 Instances (launched with key: ${KEY_NAME})"
aws ec2 describe-instances \
  --filters "Name=key-name,Values=${KEY_NAME}" \
  --query "Reservations[*].Instances[*].[InstanceId, InstanceType, State.Name, PublicIpAddress]" \
  --output table

echo -e "\n---> 2. Security Group (name: ${SG_NAME})"
aws ec2 describe-security-groups \
  --filters "Name=group-name,Values=${SG_NAME}" \
  --query "SecurityGroups[*].[GroupId, GroupName, VpcId]" \
  --output table

echo -e "\n---> 3. AWS Key Pair (name: ${KEY_NAME})"
aws ec2 describe-key-pairs \
  --filters "Name=key-name,Values=${KEY_NAME}" \
  --query "KeyPairs[*].[KeyPairId, KeyName, KeyFingerprint]" \
  --output table

echo -e "\n---> 4. Local key file (${KEY_FILE})"
if [[ -f "${SCRIPT_DIR}/${KEY_FILE}" ]]; then
  echo "Found local key file:"
  ls -l "${SCRIPT_DIR}/${KEY_FILE}"
else
  echo "Local key file '${KEY_FILE}' not found in ${SCRIPT_DIR}."
fi

echo -e "\n=================================================="
echo "                 Inventory complete               "
echo "=================================================="
