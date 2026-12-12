#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/vprofile-bootstrap.log) 2>&1

echo "Installing prerequisites..."
dnf install -y curl unzip

echo "Installing AWS CLI v2..."
cd /var/tmp
curl -fsSL https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip -o awscliv2.zip
unzip -q awscliv2.zip
./aws/install
aws --version

export AWS_REGION=eu-north-1
export ARTIFACT_BUCKET=enterprise-aws-ansible-660097708436-eu-north-1

aws s3 cp \
  "s3://${ARTIFACT_BUCKET}/vprofile/mariadb.sh" \
  /var/tmp/mariadb.sh \
  --region "$AWS_REGION"

chmod +x /var/tmp/mariadb.sh
bash /var/tmp/mariadb.sh

echo "DB bootstrap completed."
