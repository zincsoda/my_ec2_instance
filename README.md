# EC2 helper scripts

Small Bash toolkit to create a cheap Amazon Linux EC2 instance (same account defaults), connect over SSH, pause/resume to save compute, and tear everything down.

## Prerequisites

- [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) installed and configured (`aws configure` or environment variables) for the account/region you want to use.
- Permissions to create and manage EC2 key pairs, security groups, and instances in that region.

## Configuration

Defaults live in `config.sh` (key name, security group name, instance type). To override without editing the tracked file, copy the example and customize:

```bash
cp config.local.sh.example config.local.sh
# Edit config.local.sh, then run scripts as usual.
```

`*.pem` and `config.local.sh` are listed in `.gitignore` so keys and local overrides are not committed.

## Scripts

| Script | Purpose |
|--------|---------|
| `create_new_instance.sh` | Create key pair (if missing), security group with SSH (port 22), launch Amazon Linux 2023, print connect hints. |
| `connect.sh` | Resolve the **running** instance’s public IP for this key pair and `ssh` as `ec2-user`. Passes extra args to `ssh` (e.g. `./connect.sh -o StrictHostKeyChecking=accept-new`). |
| `summarize_resources.sh` | Short text summary of instance(s), security group, and keys. |
| `request_resources.sh` | Tabular inventory (AWS CLI table output). |
| `pause_instance.sh` | Stop running instance(s) for this key (saves compute; EBS may still cost). |
| `resume_instance.sh` | Start a stopped instance and show the new public IP (if multiple stopped, uses the first). |
| `terminate_instance.sh` | Terminate instance(s) for this key only (does **not** remove security group or key). Asks for confirmation. |
| `cleanup.sh` | Full teardown: terminate instances, delete security group, delete AWS key pair, remove local `.pem`. Asks for confirmation. |

## Typical flow

1. Ensure AWS CLI is using the intended region (e.g. `export AWS_DEFAULT_REGION=us-east-1` or set in `~/.aws/config`).
2. `./create_new_instance.sh`
3. `./connect.sh` (or use the `ssh` line the script prints).
4. When done for the day: `./pause_instance.sh`  
5. Next time: `./resume_instance.sh` then `./connect.sh`
6. To remove only the VM: `./terminate_instance.sh`  
7. To remove **all** project resources: `./cleanup.sh`

## Security notes

- The default security group authorizes **SSH from anywhere** (`0.0.0.0/0`). Tighten ingress in the AWS console or extend the scripts for your IP only.
- Never commit private keys; keep `*.pem` out of version control.

## License

Add a `LICENSE` file if you want an explicit open-source terms (e.g. MIT) for GitHub.
