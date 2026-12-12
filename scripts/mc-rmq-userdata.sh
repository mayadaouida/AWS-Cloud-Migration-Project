#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/vprofile-bootstrap.log) 2>&1

export AWS_REGION=eu-north-1

echo "Starting combined Memcached and RabbitMQ setup..."

# AWS CLI and SSM Agent
if ! command -v aws >/dev/null 2>&1; then
  dnf install -y curl unzip
  cd /var/tmp
  curl -fsSL https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip -o awscliv2.zip
  unzip -q -o awscliv2.zip
  ./aws/install
  rm -rf aws awscliv2.zip
  cd /
fi

if ! systemctl is-active --quiet amazon-ssm-agent; then
  dnf install -y https://s3.eu-north-1.amazonaws.com/amazon-ssm-eu-north-1/latest/linux_amd64/amazon-ssm-agent.rpm
  systemctl enable --now amazon-ssm-agent
fi

# Memcached
dnf install -y memcached

cat > /etc/sysconfig/memcached <<'CONF'
PORT="11211"
USER="memcached"
MAXCONN="1024"
CACHESIZE="128"
OPTIONS="-l 0.0.0.0 -U 0"
CONF

systemctl enable --now memcached
systemctl restart memcached

# RabbitMQ official signing keys
rpm --import https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-erlang.E495BB49CC4BBE5B.key
rpm --import https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-server.9F4587F226208342.key
rpm --import https://github.com/rabbitmq/signing-keys/releases/download/3.0/rabbitmq-release-signing-key.asc

# RabbitMQ repositories
cat > /etc/yum.repos.d/rabbitmq.repo <<'REPO'
[modern-erlang]
name=modern-erlang
baseurl=https://yum1.rabbitmq.com/erlang/el/9/$basearch
        https://yum2.rabbitmq.com/erlang/el/9/$basearch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-erlang.E495BB49CC4BBE5B.key

[modern-erlang-noarch]
name=modern-erlang-noarch
baseurl=https://yum1.rabbitmq.com/erlang/el/9/noarch
        https://yum2.rabbitmq.com/erlang/el/9/noarch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-erlang.E495BB49CC4BBE5B.key
       https://github.com/rabbitmq/signing-keys/releases/download/3.0/rabbitmq-release-signing-key.asc

[rabbitmq-el9]
name=rabbitmq-el9
baseurl=https://yum2.rabbitmq.com/rabbitmq/el/9/$basearch
        https://yum1.rabbitmq.com/rabbitmq/el/9/$basearch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-server.9F4587F226208342.key
       https://github.com/rabbitmq/signing-keys/releases/download/3.0/rabbitmq-release-signing-key.asc

[rabbitmq-el9-noarch]
name=rabbitmq-el9-noarch
baseurl=https://yum2.rabbitmq.com/rabbitmq/el/9/noarch
        https://yum1.rabbitmq.com/rabbitmq/el/9/noarch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-server.9F4587F226208342.key
       https://github.com/rabbitmq/signing-keys/releases/download/3.0/rabbitmq-release-signing-key.asc
REPO

dnf install -y logrotate erlang rabbitmq-server

systemctl enable --now rabbitmq-server
rabbitmqctl await_startup

# Configure application user using SSM SecureString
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

# Verify services
systemctl is-active --quiet memcached
systemctl is-active --quiet rabbitmq-server
ss -lnt | grep -q ':11211'
ss -lnt | grep -q ':5672'

echo "Memcached and RabbitMQ setup completed successfully."
