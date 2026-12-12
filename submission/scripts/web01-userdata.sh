#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/vprofile-web.log) 2>&1

echo "Starting Web01 setup..."

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y nginx

cat > /etc/nginx/sites-available/default <<'NGINX'
server {
    listen 80 default_server;
    listen [::]:80 default_server;

    server_name _;

    location / {
        proxy_pass http://app01.vprofile.in:8080;
        proxy_http_version 1.1;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        proxy_connect_timeout 30s;
        proxy_read_timeout 120s;
    }
}
NGINX

nginx -t
systemctl enable --now nginx
systemctl restart nginx

echo "Web01 setup completed successfully."
