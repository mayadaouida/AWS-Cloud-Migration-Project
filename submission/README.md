# AWS Cloud Migration of a Multi-Tier Java Application

## Project Overview
This project migrates the VProfile Java application to AWS using EC2, VPC networking, IAM roles, S3, Systems Manager Parameter Store, and Route 53 private DNS.

## Deployed Architecture

| Component | Service | Instance Type |
|---|---|---|
| Web01 | Nginx Reverse Proxy | t3.small |
| App01 | Apache Tomcat 10 / Java 17 | t3.small |
| DB01 | MariaDB | t3.small |
| MC/RMQ01 | Memcached + RabbitMQ | t3.small |

All four EC2 instances were deployed in the VPC public subnet for this lab environment because a NAT Gateway was not configured. Backend access is restricted through security-group rules.

## AWS Services
- Amazon EC2
- Amazon VPC, subnets, route tables, and Internet Gateway
- Security Groups
- IAM instance roles and policies
- Amazon S3 for application artifacts and installation scripts
- AWS Systems Manager Parameter Store for encrypted application secrets
- Route 53 Private Hosted Zone
- Nginx, Apache Tomcat, MariaDB, Memcached, and RabbitMQ

## Application Deployment
- Built the Java application using Maven.
- Packaged the application as `vprofile-v2.war`.
- Stored the WAR artifact in S3.
- Deployed the application on App01 using Tomcat 10 and Java 17.
- Configured Nginx on Web01 as a reverse proxy to App01.
- Configured backend services and private DNS records.

## Validation Results
- App01 Tomcat service started successfully.
- VProfile WAR deployment completed successfully.
- App01 local HTTP test returned HTTP 200.
- Public Web01 endpoint returned HTTP 200.
- VProfile Login page was successfully displayed through the public endpoint.

## Security
- EC2 instances use IAM instance profiles instead of embedded AWS credentials.
- Application passwords are stored in SSM Parameter Store as SecureString parameters.
- Security Groups restrict backend ports to the application tier.
- Secret files, environment files, database dumps, and generated WAR files are excluded from Git.

## Repository Structure
- `source/` - Java application source and Maven configuration.
- `scripts/` - EC2 user-data and service installation scripts.
- `iam/` - IAM trust and permission policy documents.
- `docs/` - Project documentation.
- `screenshots/` - Deployment and validation evidence.
- `artifacts/` - Local deployment artifacts (excluded from Git where applicable).
- `submission/` - Submission package and supporting files.

## Deployment Notes
This is a learning/lab deployment, not a production architecture. For production, private application and database tiers should use private subnets with controlled outbound access, and additional high-availability and monitoring measures.

## Cleanup
AWS resources are intentionally retained until project validation, screenshots, and GitHub submission are complete. Review the deployed resources and remove them only after explicit approval.

