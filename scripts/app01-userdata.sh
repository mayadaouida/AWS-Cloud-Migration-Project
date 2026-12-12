#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/vprofile-bootstrap.log) 2>&1

export AWS_REGION=eu-north-1
export ARTIFACT_BUCKET=enterprise-aws-ansible-660097708436-eu-north-1

echo "Installing AWS CLI..."
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y awscli

echo "Downloading application setup script..."
aws s3 cp \
  "s3://${ARTIFACT_BUCKET}/vprofile/app.sh" \
  /var/tmp/app.sh \
  --region "$AWS_REGION"

chmod +x /var/tmp/app.sh

echo "Starting App01 bootstrap..."
bash /var/tmp/app.sh

echo "App01 bootstrap completed."
