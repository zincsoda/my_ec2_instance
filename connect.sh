#!/usr/bin/env bash
# SSH to the running EC2 instance that uses this repo's key pair (resolves public IP via AWS).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config.sh
source "${SCRIPT_DIR}/config.sh"

KEY_PATH="${SCRIPT_DIR}/${KEY_FILE}"

if [[ ! -f "${KEY_PATH}" ]]; then
  echo "Key file not found: ${KEY_PATH}" >&2
  echo "Create an instance first with ./create_new_instance.sh or place ${KEY_FILE} in ${SCRIPT_DIR}" >&2
  exit 1
fi

PUBLIC_IP=$(aws ec2 describe-instances \
  --filters "Name=key-name,Values=${KEY_NAME}" "Name=instance-state-name,Values=running" \
  --query "Reservations[0].Instances[0].PublicIpAddress" \
  --output text)

if [[ -z "${PUBLIC_IP}" || "${PUBLIC_IP}" == "None" ]]; then
  echo "No running instance found for key pair ${KEY_NAME}." >&2
  echo "Start a stopped instance with ./resume_instance.sh or create one with ./create_new_instance.sh" >&2
  exit 1
fi

exec ssh -i "${KEY_PATH}" "ec2-user@${PUBLIC_IP}" "$@"
