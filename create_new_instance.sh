#!/usr/bin/env bash
# Creates key pair, security group (SSH), launches Amazon Linux 2023 EC2.

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config.sh
source "${SCRIPT_DIR}/config.sh"

echo "=========================================="
echo "    Starting EC2 Instance Setup...        "
echo "=========================================="

echo "1. Creating Key Pair: ${KEY_NAME}..."
if [[ -f "${SCRIPT_DIR}/${KEY_FILE}" ]]; then
  echo "   [Warning] Local key file ${KEY_FILE} already exists. Skipping key creation."
else
  aws ec2 create-key-pair \
    --key-name "${KEY_NAME}" \
    --query 'KeyMaterial' \
    --output text >"${SCRIPT_DIR}/${KEY_FILE}"
  chmod 400 "${SCRIPT_DIR}/${KEY_FILE}"
  echo "   Key Pair created and saved to ${KEY_FILE}"
fi

echo "2. Creating Security Group: ${SG_NAME}..."
SG_ID=$(aws ec2 describe-security-groups \
  --filters "Name=group-name,Values=${SG_NAME}" \
  --query "SecurityGroups[0].GroupId" \
  --output text 2>/dev/null) || true

if [[ -z "${SG_ID}" || "${SG_ID}" == "None" ]]; then
  SG_ID=$(aws ec2 create-security-group \
    --group-name "${SG_NAME}" \
    --description "Security group created from CLI setup script" \
    --query 'GroupId' \
    --output text)
  echo "   Security Group created with ID: ${SG_ID}"

  echo "3. Adding SSH access (port 22) to Security Group..."
  aws ec2 authorize-security-group-ingress \
    --group-id "${SG_ID}" \
    --protocol tcp \
    --port 22 \
    --cidr 0.0.0.0/0 >/dev/null
else
  echo "   [Warning] Security Group ${SG_NAME} already exists with ID: ${SG_ID}. Skipping creation."
fi

echo "4. Finding the latest Amazon Linux 2023 AMI..."
AMI_ID=""
if AMI_ID=$(aws ssm get-parameters \
  --names /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --query 'Parameters[0].Value' \
  --output text 2>/dev/null) && [[ -n "${AMI_ID}" && "${AMI_ID}" != "None" ]]; then
  :
else
  AMI_ID=$(aws ec2 describe-images \
    --owners amazon \
    --filters "Name=name,Values=al2023-ami-*-x86_64" "Name=state,Values=available" \
    --query "sort_by(Images, &CreationDate)[-1].ImageId" \
    --output text)
fi
echo "   Found AMI ID: ${AMI_ID}"

echo "5. Launching the EC2 Instance (${INSTANCE_TYPE})..."
INSTANCE_ID=$(aws ec2 run-instances \
  --image-id "${AMI_ID}" \
  --count 1 \
  --instance-type "${INSTANCE_TYPE}" \
  --key-name "${KEY_NAME}" \
  --security-group-ids "${SG_ID}" \
  --query 'Instances[0].InstanceId' \
  --output text)
echo "   Instance launched with ID: ${INSTANCE_ID}"

echo "6. Waiting for the instance to boot up (this takes about 30-60 seconds)..."
aws ec2 wait instance-running --instance-ids "${INSTANCE_ID}"

PUBLIC_IP=$(aws ec2 describe-instances \
  --instance-ids "${INSTANCE_ID}" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' \
  --output text)

echo "=========================================="
echo "              SETUP COMPLETE!             "
echo "=========================================="
echo "Instance ID : ${INSTANCE_ID}"
echo "Public IP   : ${PUBLIC_IP}"
echo ""
echo "You can now connect to your instance using:"
echo "ssh -i ${KEY_FILE} ec2-user@${PUBLIC_IP}"
echo "Or from this directory: ./connect.sh"
echo "=========================================="
