#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/vprofile-mariadb.log) 2>&1

echo "Starting MariaDB setup..."

: "${AWS_REGION:?AWS_REGION is required}"
: "${ARTIFACT_BUCKET:?ARTIFACT_BUCKET is required}"

DB_NAME="accounts"
DB_USER="vprofile_app"
DB_PASSWORD_PARAMETER="/vprofile/prod/db/password"

dnf install -y mariadb105-server

systemctl enable --now mariadb

# Configure MariaDB to accept connections from the private network.
cat > /etc/my.cnf.d/vprofile.cnf <<'CNF'
[mysqld]
bind-address=0.0.0.0
CNF

systemctl restart mariadb

# Retrieve the application password securely from SSM.
DB_PASSWORD="$(aws ssm get-parameter \
  --region "$AWS_REGION" \
  --name "$DB_PASSWORD_PARAMETER" \
  --with-decryption \
  --query 'Parameter.Value' \
  --output text)"

if [[ -z "$DB_PASSWORD" || "$DB_PASSWORD" == "None" ]]; then
  echo "ERROR: Could not retrieve database password."
  exit 1
fi

# Create the database and a restricted application account.
mysql <<SQL
CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\`;
CREATE USER IF NOT EXISTS '${DB_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
ALTER USER '${DB_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, ALTER, INDEX, DROP
ON \`${DB_NAME}\`.* TO '${DB_USER}'@'%';
FLUSH PRIVILEGES;
SQL

unset DB_PASSWORD

# Download and import the application database dump.
aws s3 cp \
  "s3://${ARTIFACT_BUCKET}/vprofile/db_backup.sql" \
  /tmp/db_backup.sql \
  --region "$AWS_REGION"

mysql "$DB_NAME" < /tmp/db_backup.sql
rm -f /tmp/db_backup.sql

echo "MariaDB setup completed successfully."
