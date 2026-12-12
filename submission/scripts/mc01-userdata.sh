#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/vprofile-bootstrap.log) 2>&1

echo "Installing SSM Agent..."
dnf install -y https://s3.eu-north-1.amazonaws.com/amazon-ssm-eu-north-1/latest/linux_amd64/amazon-ssm-agent.rpm
systemctl enable --now amazon-ssm-agent

echo "Installing Memcached..."
dnf install -y memcached

cat > /etc/sysconfig/memcached <<'CONF'
PORT="11211"
USER="memcached"
MAXCONN="1024"
CACHESIZE="256"
OPTIONS="-l 0.0.0.0 -U 0"
CONF

systemctl enable --now memcached
systemctl restart memcached

ss -lnt | grep -q ':11211'

echo "Memcached setup completed successfully."
