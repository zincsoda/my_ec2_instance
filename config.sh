#!/usr/bin/env bash
# Shared configuration for EC2 helper scripts. Copy config.local.sh.example to
# config.local.sh to override defaults without editing tracked files.

_EC2_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

KEY_NAME="${KEY_NAME:-MyCLIKeyPair}"
SG_NAME="${SG_NAME:-MyCLISecurityGroup}"
INSTANCE_TYPE="${INSTANCE_TYPE:-t2.micro}"

if [[ -f "${_EC2_ROOT}/config.local.sh" ]]; then
  # shellcheck disable=SC1091
  source "${_EC2_ROOT}/config.local.sh"
fi

KEY_FILE="${KEY_NAME}.pem"
