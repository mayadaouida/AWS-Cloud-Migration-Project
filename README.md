# AWS Cloud Migration of a Multi-Tier Java Application

## 1. Project Overview

This project demonstrates the migration and deployment of the VProfile multi-tier Java web application on Amazon Web Services (AWS).

The objective is to build an AWS-based infrastructure, deploy the application across multiple EC2 instances, configure network connectivity between application components, and integrate AWS services for artifact storage, secrets management, identity and access management, and private DNS resolution.

The deployment uses a combination of AWS infrastructure services and open-source technologies to provide a functional multi-tier application environment.

## 2. Project Objectives

- Deploy a Java-based web application on AWS.
- Design and configure a custom Amazon VPC.
- Deploy EC2 instances for the web, application, database, and backend services.
- Configure Nginx as a reverse proxy.
- Deploy the Java application using Apache Tomcat.
- Configure backend connectivity using security groups.
- Implement private DNS resolution using Amazon Route 53.
- Store application artifacts and installation scripts in Amazon S3.
- Secure application passwords using AWS Systems Manager Parameter Store.
- Use IAM instance roles to provide AWS service access.
- Validate application availability through HTTP testing.

## 3. Deployed Architecture

### Infrastructure Overview

The application is deployed using four EC2 instances with the following roles:

| Instance | Role | Technology | Instance Type |
|---|---|---|---|
| Web01 | Web / Reverse Proxy | Nginx | t3.small |
| App01 | Application Server | Apache Tomcat 10 / Java 17 | t3.small |
| DB01 | Database Server | MariaDB | t3.small |
| MC/RMQ01 | Backend Services | Memcached / RabbitMQ | t3.small |

Memcached and RabbitMQ are hosted on the same EC2 instance in this lab deployment.

### Application Request Flow

1. A user accesses the application through the public Web01 endpoint.
2. Nginx receives the incoming HTTP request.
3. Nginx forwards the request to the Tomcat application server.
4. The application communicates with its backend services using private DNS names.
5. MariaDB provides database services, while Memcached and RabbitMQ provide caching and messaging functionality.

### Public Application Endpoint

- **URL:** http://51.20.78.126
- **Web Server:** Nginx
- **Application Server:** Apache Tomcat 10
- **Application:** VProfile Login Page

The public endpoint was successfully tested and returned HTTP 200.

## 4. AWS Network Infrastructure

### Amazon VPC

A custom VPC was created for the project.

| Configuration | Value |
|---|---|
| VPC Name | vprofile-vpc |
| VPC ID | vpc-0677316d12794b4b7 |
| IPv4 CIDR | 10.0.0.0/16 |
| AWS Region | eu-north-1 (Stockholm) |

### Subnet Configuration

Two subnets were created within the custom VPC.

| Subnet | CIDR Block | Route Table | Internet Access |
|---|---|---|---|
| vprofile-public-subnet | 10.0.1.0/24 | vprofile-public-rt | Public |
| vprofile-private-subnet | 10.0.2.0/24 | vprofile-private-rt | Private |

An Internet Gateway was attached to the VPC, and the public route table was configured with an internet route.

The private route table contains the local VPC route only.

**Deployment Note:** All four EC2 instances were deployed in the public subnet during this lab because a NAT Gateway was not configured. The private subnet was created but does not currently host the application instances.

## 5. EC2 Instance Configuration

The following instances were provisioned:

| Server | Private IP | Main Responsibility |
|---|---|---|
| Web01 | 10.0.1.228 | Nginx reverse proxy |
| App01 | 10.0.1.130 | Java application hosting |
| DB01 | 10.0.1.52 | MariaDB database |
| MC/RMQ01 | 10.0.1.147 | Memcached and RabbitMQ |

All instances use the t3.small instance type.

### Web01

- Nginx installed and configured.
- Configured as a reverse proxy.
- Forwards application requests to App01.
- Exposes the public HTTP endpoint.

### App01

- Java 17 installed.
- Apache Tomcat 10 configured.
- VProfile WAR package deployed.
- Application successfully served through Tomcat.

### DB01

- MariaDB installed and configured.
- Used as the application's database backend.

### MC/RMQ01

- Memcached configured for caching.
- RabbitMQ configured for messaging.
- Both services operate on the same EC2 instance.

## 6. Security Configuration

AWS Security Groups were configured to control communication between application components.

| Security Group | Port | Source |
|---|---:|---|
| WEB | TCP 80 | Public internet |
| APP | TCP 8080 | WEB Security Group |
| DB | TCP 3306 | APP Security Group |
| MC | TCP 11211 | APP Security Group |
| RMQ | TCP 5672 | APP Security Group |

Backend service ports are restricted to traffic originating from the application tier.

No inbound SSH access was configured in these security groups.

### IAM Roles

Dedicated IAM instance roles were created for the EC2 instances:

- vprofile-web01-role
- vprofile-app01-role
- vprofile-db01-role
- vprofile-mc01-role
- vprofile-rmq01-role

The roles use the AWS Systems Manager ManagedInstanceCore policy to support Systems Manager managed-instance functionality.

## 7. AWS Services Integration

### Amazon S3

An S3 bucket was created to store application deployment artifacts and installation scripts.

**Bucket Name:**

`enterprise-aws-ansible-660097708436-eu-north-1`

Project objects include:

- `vprofile/app.sh`
- `vprofile/mariadb.sh`
- `vprofile/db_backup.sql`
- `vprofile/vprofile-v2.war`

### AWS Systems Manager Parameter Store

Parameter Store is used to securely store application passwords as encrypted SecureString parameters.

Configured parameters:

- `/vprofile/prod/db/password`
- `/vprofile/prod/rabbitmq/password`

This approach avoids embedding application passwords directly in deployment documentation.

### Amazon Route 53

A private hosted zone was configured for internal DNS resolution.

**Hosted Zone:** `vprofile.in`

The following DNS records were configured:

| DNS Record | Private IP |
|---|---|
| db01.vprofile.in | 10.0.1.52 |
| app01.vprofile.in | 10.0.1.130 |
| mc01.vprofile.in | 10.0.1.147 |
| rmq01.vprofile.in | 10.0.1.147 |

The hosted zone is associated with the project VPC, allowing internal resources to resolve backend services using DNS names.

## 8. Application Deployment Process

The application deployment involved the following major steps:

1. Prepared the VProfile Java application source code.
2. Built the application using Maven.
3. Generated the `vprofile-v2.war` deployment artifact.
4. Uploaded the WAR package and installation scripts to Amazon S3.
5. Provisioned the required EC2 instances.
6. Installed and configured the database and backend services.
7. Installed Java 17 and Apache Tomcat 10 on App01.
8. Deployed the WAR package to Tomcat.
9. Configured Nginx on Web01 as a reverse proxy.
10. Configured internal DNS records using Route 53.
11. Validated application connectivity and HTTP responses.

## 9. Testing and Validation

The deployment was validated through service and application-level tests.

| Test | Expected Result | Actual Result |
|---|---|---|
| EC2 instance provisioning | Instances available | Successful |
| MariaDB deployment | Database service configured | Successful |
| Tomcat service | Tomcat running | Successful |
| WAR deployment | Application deployed | Successful |
| App01 local HTTP test | HTTP 200 | Passed |
| Public Web01 HTTP test | HTTP 200 | Passed |
| Application page access | VProfile Login page displayed | Passed |
| MariaDB persistent storage | Database service configured | Configured |

**Application Validation Result**

The VProfile Login page was successfully accessed through the public Web01 endpoint.

Public URL: http://51.20.78.126

## 10. Deployment Evidence

The following screenshots document the AWS infrastructure and application deployment.

### Application Validation

![VProfile Login Success](screenshots/vprofile-login-success.png)

### EC2 Infrastructure

![AWS EC2 Instances](screenshots/aws-ec2-instances.png)

### Network Infrastructure

![AWS VPC](screenshots/aws-vpc.png)

![AWS Subnets](screenshots/aws-subnets.png)

### Security Configuration

![AWS Security Groups](screenshots/aws-security-groups.png)

### DNS Configuration

![Route 53 Hosted Zone](screenshots/aws-route53-zone.png)

![Route 53 DNS Records](screenshots/aws-route53-records.png)

### AWS Services Integration

![SSM Parameters](screenshots/aws-ssm-parameters.png)

![S3 Bucket](screenshots/aws-s3-bucket.png)

![IAM Roles](screenshots/aws-iam-roles.png)

## 11. Challenges and Technical Considerations

During deployment, the following implementation considerations were addressed:

- The EC2 instance quota influenced the deployment capacity.
- The private subnet was created, but a NAT Gateway was not configured.
- Consequently, all four application instances were deployed in the public subnet for this lab.
- Memcached and RabbitMQ were combined on one EC2 instance.
- Backend access was restricted using Security Group source references.
- Application deployment and reverse proxy connectivity were validated independently.

These decisions reflect the actual deployed lab environment.

## 12. Future Improvements

The following improvements are recommended for a production-ready architecture:

- Move application and database instances into private subnets.
- Configure a NAT Gateway or suitable controlled outbound connectivity where required.
- Separate Memcached and RabbitMQ into dedicated instances.
- Enable HTTPS using an appropriate TLS certificate.
- Introduce an Application Load Balancer.
- Implement automated backups and recovery procedures.
- Integrate CloudWatch monitoring, logs, and alarms.
- Improve availability through multi-AZ deployment.
- Apply more restrictive IAM policies following least-privilege principles.

## 13. Repository Structure

```text
AWS-Cloud-Migration-Project/
├── docs/
├── iam/
├── scripts/
├── screenshots/
├── source/
├── submission/
├── artifacts/
├── .gitignore
└── README.md
```

- `source/` – Java application source code and Maven configuration.
- `scripts/` – Deployment and service installation scripts.
- `iam/` – IAM trust and permission policy documents.
- `docs/` – Supporting project documentation.
- `screenshots/` – AWS infrastructure and deployment evidence.
- `submission/` – Submission documentation and supporting materials.
- `artifacts/` – Local deployment artifacts, excluded from Git where applicable.

## 14. Conclusion

This project demonstrates the deployment of a multi-tier Java application on AWS using EC2, VPC, IAM, S3, Systems Manager Parameter Store, and Route 53.

The VProfile application was successfully deployed using Apache Tomcat and exposed through an Nginx reverse proxy. Backend connectivity, private DNS resolution, security group restrictions, and application availability were configured and validated.

The project provides practical experience in AWS infrastructure provisioning, Linux server administration, application deployment, cloud networking, and security configuration.

> Note: The AWS resources were deleted after validation to avoid charges. See the screenshots for deployment evidence.
