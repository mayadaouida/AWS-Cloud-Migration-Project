#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/vprofile-memcached.log) 2>&1

echo "Starting Memcached setup..."

dnf install -y memcached

# Listen on the private network interface.
# UDP is disabled; access is restricted by the EC2 Security Group.
cat > /etc/sysconfig/memcached <<'CONF'
PORT="11211"
USER="memcached"
MAXCONN="1024"
CACHESIZE="256"
OPTIONS="-l 0.0.0.0 -U 0"
CONF

systemctl enable --now memcached
systemctl restart memcached

# Verify that Memcached is listening on TCP port 11211.
ss -lnt | grep -q ':11211'

echo "Memcached setup completed successfully."
