#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/vprofile-bootstrap.log) 2>&1

export AWS_REGION=eu-north-1

echo "Installing prerequisites..."
dnf install -y curl unzip logrotate

echo "Installing AWS CLI v2..."
cd /var/tmp
curl -fsSL https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip -o awscliv2.zip
unzip -q awscliv2.zip
./aws/install

echo "Adding RabbitMQ repositories..."
rpm --import https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-erlang.E495BB49CC4BBE5B.key
rpm --import https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-server.9F4587F226208342.key
rpm --import https://github.com/rabbitmq/signing-keys/releases/download/3.0/rabbitmq-release-signing-key.asc

cat > /etc/yum.repos.d/rabbitmq.repo <<'REPO'
[modern-erlang]
name=modern-erlang-el9
baseurl=https://yum1.rabbitmq.com/erlang/el/9/$basearch
        https://yum2.rabbitmq.com/erlang/el/9/$basearch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-erlang.E495BB49CC4BBE5B.key

[modern-erlang-noarch]
name=modern-erlang-el9-noarch
baseurl=https://yum1.rabbitmq.com/erlang/el/9/noarch
        https://yum2.rabbitmq.com/erlang/el/9/noarch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-erlang.E495BB49CC4BBE5B.key

[rabbitmq-el9]
name=rabbitmq-el9
baseurl=https://yum2.rabbitmq.com/rabbitmq/el/9/$basearch
        https://yum1.rabbitmq.com/rabbitmq/el/9/$basearch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-server.9F4587F226208342.key

[rabbitmq-el9-noarch]
name=rabbitmq-el9-noarch
baseurl=https://yum2.rabbitmq.com/rabbitmq/el/9/noarch
        https://yum1.rabbitmq.com/rabbitmq/el/9/noarch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-server.9F4587F226208342.key
REPO

echo "Installing RabbitMQ and Erlang..."
dnf install -y erlang rabbitmq-server

systemctl enable --now rabbitmq-server
rabbitmqctl await_startup

echo "Configuring application user..."
RABBIT_PASSWORD="$(aws ssm get-parameter \
  --region "$AWS_REGION" \
  --name "/vprofile/prod/rabbitmq/password" \
  --with-decryption \
  --query 'Parameter.Value' \
  --output text)"

if [[ -z "$RABBIT_PASSWORD" || "$RABBIT_PASSWORD" == "None" ]]; then
  echo "ERROR: Could not retrieve RabbitMQ password."
  exit 1
fi

if rabbitmqctl list_users -q | awk '{print $1}' | grep -Fxq "vprofile_app"; then
  rabbitmqctl change_password vprofile_app "$RABBIT_PASSWORD"
else
  rabbitmqctl add_user vprofile_app "$RABBIT_PASSWORD"
fi

rabbitmqctl set_permissions -p / vprofile_app '.*' '.*' '.*'
rabbitmqctl delete_user guest 2>/dev/null || true

unset RABBIT_PASSWORD

echo "RabbitMQ setup completed successfully."
