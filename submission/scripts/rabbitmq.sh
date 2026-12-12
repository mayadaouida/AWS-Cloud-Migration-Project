#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/vprofile-rabbitmq.log) 2>&1

echo "Starting RabbitMQ setup..."

: "${AWS_REGION:?AWS_REGION is required}"

RABBIT_USER="vprofile_app"
RABBIT_PASSWORD_PARAMETER="/vprofile/prod/rabbitmq/password"

dnf install -y rabbitmq-server awscli

systemctl enable --now rabbitmq-server

RABBIT_PASSWORD="$(aws ssm get-parameter \
  --region "$AWS_REGION" \
  --name "$RABBIT_PASSWORD_PARAMETER" \
  --with-decryption \
  --query 'Parameter.Value' \
  --output text)"

if [[ -z "$RABBIT_PASSWORD" || "$RABBIT_PASSWORD" == "None" ]]; then
  echo "ERROR: Could not retrieve RabbitMQ password."
  exit 1
fi

rabbitmqctl await_startup

# Create or update the dedicated application account.
if rabbitmqctl list_users -q | awk '{print $1}' | grep -Fxq "$RABBIT_USER"; then
  rabbitmqctl change_password "$RABBIT_USER" "$RABBIT_PASSWORD"
else
  rabbitmqctl add_user "$RABBIT_USER" "$RABBIT_PASSWORD"
fi

# Grant access only to the application's virtual host.
rabbitmqctl set_permissions -p / "$RABBIT_USER" '.*' '.*' '.*'

# Remove the default guest account.
rabbitmqctl delete_user guest 2>/dev/null || true

unset RABBIT_PASSWORD

echo "RabbitMQ setup completed successfully."
