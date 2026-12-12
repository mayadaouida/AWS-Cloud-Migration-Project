#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/vprofile-app.log) 2>&1

echo "Starting VProfile application server setup..."

: "${AWS_REGION:?AWS_REGION is required}"
: "${ARTIFACT_BUCKET:?ARTIFACT_BUCKET is required}"

DB_PASSWORD_PARAMETER="/vprofile/prod/db/password"
RABBIT_PASSWORD_PARAMETER="/vprofile/prod/rabbitmq/password"

# Install Java 17, Tomcat 10 and AWS CLI
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  openjdk-17-jre-headless tomcat10 awscli python3

# Retrieve application passwords from AWS Systems Manager
DB_PASSWORD="$(aws ssm get-parameter \
  --region "$AWS_REGION" \
  --name "$DB_PASSWORD_PARAMETER" \
  --with-decryption \
  --query 'Parameter.Value' --output text)"

RABBIT_PASSWORD="$(aws ssm get-parameter \
  --region "$AWS_REGION" \
  --name "$RABBIT_PASSWORD_PARAMETER" \
  --with-decryption \
  --query 'Parameter.Value' --output text)"

if [[ -z "$DB_PASSWORD" || "$DB_PASSWORD" == "None" ||
      -z "$RABBIT_PASSWORD" || "$RABBIT_PASSWORD" == "None" ]]; then
  echo "ERROR: Could not retrieve application passwords."
  exit 1
fi

# Write secrets outside the WAR file
install -d -o root -g tomcat -m 0750 /etc/vprofile

DB_PASSWORD="$DB_PASSWORD" RABBIT_PASSWORD="$RABBIT_PASSWORD" \
python3 - <<'PY'
import os

def escape(value):
    return (value.replace("\\", "\\\\")
                 .replace("\n", "\\n")
                 .replace("\r", "\\r")
                 .replace(":", "\\:")
                 .replace("=", "\\=")
                 .replace(" ", "\\ "))

with open("/etc/vprofile/application-secrets.properties", "w") as f:
    f.write("jdbc.password=" + escape(os.environ["DB_PASSWORD"]) + "\n")
    f.write("rabbitmq.password=" + escape(os.environ["RABBIT_PASSWORD"]) + "\n")
PY

chown root:tomcat /etc/vprofile/application-secrets.properties
chmod 0640 /etc/vprofile/application-secrets.properties
unset DB_PASSWORD RABBIT_PASSWORD

# Download and deploy the application
aws s3 cp \
  "s3://${ARTIFACT_BUCKET}/vprofile/vprofile-v2.war" \
  /var/lib/tomcat10/webapps/ROOT.war \
  --region "$AWS_REGION"

chown tomcat:tomcat /var/lib/tomcat10/webapps/ROOT.war

mkdir -p /etc/systemd/system/tomcat10.service.d

cat > /etc/systemd/system/tomcat10.service.d/memory.conf <<'CONF'
[Service]
Environment="JAVA_OPTS=-Xms256m -Xmx768m"
CONF

systemctl daemon-reload
systemctl enable tomcat10
systemctl restart tomcat10

echo "VProfile application server setup completed."
