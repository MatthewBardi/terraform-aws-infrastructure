# Multi-Environment AWS Infrastructure with Terraform

[![Terraform](https://img.shields.io/badge/terraform-%235835CC.svg?style=for-the-badge&logo=terraform&logoColor=white)](https://terraform.io/)
[![AWS](https://img.shields.io/badge/AWS-%23FF9900.svg?style=for-the-badge&logo=amazon-aws&logoColor=white)](https://aws.amazon.com/)
[![PostgreSQL](https://img.shields.io/badge/postgres-%23316192.svg?style=for-the-badge&logo=postgresql&logoColor=white)](https://www.postgresql.org/)

A production-ready, multi-environment AWS infrastructure built with Terraform featuring auto-scaling web applications, load balancing, and managed databases across development, staging, and production environments.

## 🏗️ Architecture Overview

```
Internet
    ↓
Application Load Balancer (Multi-AZ)
    ↓
Auto Scaling Group (EC2 Instances)
    ↓
RDS PostgreSQL (Multi-AZ in Prod)
```

## 🚀 Key Features

### **Infrastructure as Code**
- ✅ **Terraform modules** for reusable infrastructure components
- ✅ **Environment-specific configurations** (dev/staging/prod)
- ✅ **State management** with S3 backend and DynamoDB locking
- ✅ **Consistent tagging** and resource naming

### **High Availability & Scalability**
- ✅ **Multi-AZ deployment** across 3 availability zones
- ✅ **Auto Scaling Groups** with CPU-based scaling policies
- ✅ **Application Load Balancer** with health checks
- ✅ **RDS Multi-AZ** for database high availability (prod)

### **Security Best Practices**
- ✅ **VPC with public/private subnets** for network isolation
- ✅ **Security groups** with least-privilege access
- ✅ **Encrypted storage** for databases and EBS volumes
- ✅ **IAM roles and policies** for secure AWS service access
- ✅ **VPC Flow Logs** for network monitoring
- ✅ **Bastion host** for secure SSH access

### **Monitoring & Observability**
- ✅ **CloudWatch alarms** for infrastructure monitoring
- ✅ **Performance Insights** for database performance
- ✅ **Enhanced monitoring** for detailed metrics
- ✅ **Access logs** for load balancer traffic analysis
- ✅ **Automated alerting** for performance thresholds

### **Operational Excellence**
- ✅ **Zero-downtime deployments** with rolling updates
- ✅ **Automated backups** with point-in-time recovery
- ✅ **Instance refresh** for configuration updates
- ✅ **Secrets management** with AWS Secrets Manager
- ✅ **Cost optimization** through environment-specific sizing

## 📁 Project Structure

```
terraform-multi-env/
├── environments/           # Environment-specific configurations
│   ├── dev/
│   ├── staging/
│   └── prod/
├── modules/               # Reusable Terraform modules
│   ├── vpc/              # Virtual Private Cloud
│   ├── compute/          # EC2, Auto Scaling, Launch Templates
│   ├── loadbalancer/     # Application Load Balancer
│   └── database/         # RDS PostgreSQL
├── scripts/              # Utility scripts
│   ├── setup-backend.sh  # S3 backend setup
│   └── user-data.sh      # EC2 bootstrap script
└── README.md
```

## 🛠️ Prerequisites

1. **AWS CLI** installed and configured
   ```bash
   aws configure
   ```

2. **Terraform** installed (>= 1.0)
   ```bash
   # macOS
   brew install terraform
   
   # Windows
   choco install terraform
   
   # Linux
   wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
   ```

3. **AWS Permissions** - Your AWS user needs permissions for:
   - EC2, VPC, ELB, RDS, IAM, S3, CloudWatch, Route53

## 🚀 Quick Start

### Step 1: Clone and Setup

```bash
git clone <your-repo-url>
cd terraform-multi-env
```

### Step 2: Set Up Terraform Backend

```bash
# Make script executable (Linux/macOS)
chmod +x scripts/setup-backend.sh

# Run backend setup
./scripts/setup-backend.sh
```

This creates:
- S3 bucket for Terraform state (encrypted, versioned)
- DynamoDB table for state locking
- Proper IAM permissions

### Step 3: Create SSH Key Pair (Optional)

```bash
# Create key pair for EC2 access
aws ec2 create-key-pair --key-name terraform-demo-key --query 'KeyMaterial' --output text > ~/.ssh/terraform-demo-key.pem
chmod 400 ~/.ssh/terraform-demo-key.pem
```

### Step 4: Deploy Infrastructure

#### Development Environment
```bash
cd environments/dev

# Initialize Terraform
terraform init

# Review deployment plan
terraform plan

# Deploy infrastructure
terraform apply
```

#### Staging Environment
```bash
cd ../staging

terraform init
terraform plan
terraform apply
```

#### Production Environment
```bash
cd ../prod

terraform init
terraform plan
terraform apply
```

### Step 5: Access Your Application

After deployment completes:
```bash
# Get load balancer URL
terraform output load_balancer_url

# Access your demo application
open $(terraform output -raw load_balancer_url)
```

## 🌍 Environment Configurations

| Feature | Development | Staging | Production |
|---------|------------|---------|------------|
| **EC2 Instances** | 1-3 t3.micro | 2-6 t3.small | 3-15 t3.medium |
| **Database** | Single-AZ db.t3.micro | Single-AZ db.t3.small | Multi-AZ db.t3.medium |
| **Backup Retention** | 3 days | 7 days | 30 days |
| **Deletion Protection** | Disabled | Disabled | Enabled |
| **Performance Insights** | Disabled | Enabled | Enabled |
| **Enhanced Monitoring** | Disabled | Enabled | Enabled |
| **WAF** | Disabled | Disabled | Enabled |
| **Route53 Health Checks** | Disabled | Disabled | Enabled |

## 📊 Monitoring & Alerts

### CloudWatch Alarms Created

**Auto Scaling:**
- CPU utilization > 75% → Scale up
- CPU utilization < 25% → Scale down

**Load Balancer:**
- Target response time > 500ms
- HTTP 5XX errors > 10/5min
- Unhealthy hosts > 0

**Database:**
- CPU utilization > 75%
- Free storage space < 2GB
- Database connections > 80
- Freeable memory < 128MB

### Accessing Logs

```bash
# VPC Flow Logs
aws logs describe-log-groups --log-group-name-prefix "/aws/vpc/flowlogs"

# Database Logs
aws logs describe-log-groups --log-group-name-prefix "/aws/rds/instance"

# Load Balancer Access Logs
aws s3 ls s3://your-alb-access-logs-bucket/
```

## 🔐 Security Features

### Network Security
- **Private subnets** for application and database tiers
- **Public subnets** only for load balancer and bastion
- **Security groups** with restrictive ingress rules
- **NACLs** for additional network-level protection

### Data Security
- **Encryption at rest** for RDS and EBS volumes
- **Encryption in transit** with HTTPS/TLS
- **KMS key management** for encryption keys
- **Secrets Manager** for database credentials

### Access Control
- **IAM roles** with least-privilege permissions
- **Instance profiles** for secure AWS API access
- **Bastion host** for SSH access to private instances
- **VPC endpoints** for secure AWS service access

## 🔧 Customization

### Adding New Environments

1. Create new directory: `environments/staging2/`
2. Copy configuration from existing environment
3. Modify `terraform.tfvars` for environment-specific values
4. Update backend configuration with unique state key

### Modifying Instance Types

Edit `terraform.tfvars` in your environment:
```hcl
# Override default instance types
instance_type = "t3.large"
min_size = 2
max_size = 10
desired_capacity = 4

# Database configuration
db_instance_class = "db.r5.large"
```

### Adding Custom Monitoring

```hcl
# Add custom CloudWatch alarm
resource "aws_cloudwatch_metric_alarm" "custom_metric" {
  alarm_name = "custom-application-metric"
  # ... alarm configuration
}
```

## 🛠️ Troubleshooting

### Common Issues

**Backend Setup Fails:**
```bash
# Check AWS credentials
aws sts get-caller-identity

# Verify permissions
aws iam get-user --user-name $(aws sts get-caller-identity --query User.UserName --output text)
```

**Terraform Apply Fails:**
```bash
# Check Terraform version
terraform version

# Validate configuration
terraform validate

# Format code
terraform fmt -recursive
```

**Can't Connect to Instances:**
```bash
# Use Systems Manager Session Manager
aws ssm start-session --target i-1234567890abcdef0

# Or via bastion host
ssh -i ~/.ssh/terraform-demo-key.pem ec2-user@<bastion-ip>
ssh <private-instance-ip>
```

**Database Connection Issues:**
```bash
# Check security groups
aws ec2 describe-security-groups --group-ids sg-xxxxxxxxx

# Test connectivity from EC2 instance
telnet <rds-endpoint> 5432
```

## 📈 Performance Optimization

### Cost Optimization Tips

1. **Use Spot Instances** for non-critical workloads:
   ```hcl
   mixed_instances_policy {
     instances_distribution {
       spot_instance_pools = 2
       spot_allocation_strategy = "diversified"
     }
   }
   ```

2. **Enable Storage Autoscaling** to avoid over-provisioning:
   ```hcl
   max_allocated_storage = 1000  # Enables autoscaling
   ```

3. **Use GP3 Storage** for better price/performance:
   ```hcl
   storage_type = "gp3"
   storage_throughput = 125
   ```

### Scaling Recommendations

- **Horizontal Scaling**: Increase `max_size` in Auto Scaling Groups
- **Vertical Scaling**: Upgrade `instance_type` and `db_instance_class`
- **Database Read Replicas**: Add for read-heavy workloads
- **CloudFront CDN**: Add for global content delivery

## 🧹 Cleanup

### Destroy Infrastructure

```bash
# Destroy in reverse order: prod → staging → dev
cd environments/prod
terraform destroy

cd ../staging  
terraform destroy

cd ../dev
terraform destroy
```

### Clean Up Backend Resources

```bash
# List and delete S3 bucket contents
aws s3 rm s3://your-terraform-state-bucket --recursive
aws s3 rb s3://your-terraform-state-bucket

# Delete DynamoDB table
aws dynamodb delete-table --table-name terraform-locks
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-feature`
3. Make changes and test thoroughly
4. Commit changes: `git commit -am 'Add new feature'`
5. Push to branch: `git push origin feature/new-feature`
6. Create a Pull Request

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)
- [Terraform Best Practices](https://www.terraform-best-practices.com/)

## 📞 Support

- **Issues**: Please create GitHub issues for bugs or feature requests
- **Discussions**: Use GitHub Discussions for questions and community support
- **Documentation**: Check the `/docs` folder for additional guides

---

**⭐ Star this repository if it helped you build better infrastructure!**