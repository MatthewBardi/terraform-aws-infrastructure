#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
AWS_REGION="us-west-2"
BUCKET_PREFIX="terraform-state"
DYNAMODB_TABLE="terraform-locks"

echo -e "${BLUE}Setting up Terraform Backend Infrastructure${NC}"
echo "=========================================="

# Check if AWS CLI is installed and configured
if ! command -v aws &> /dev/null; then
    echo -e "${RED}Error: AWS CLI is not installed${NC}"
    echo "Please install AWS CLI and configure it with your credentials"
    exit 1
fi

# Check if AWS credentials are configured
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}Error: AWS credentials not configured${NC}"
    echo "Please run 'aws configure' to set up your credentials"
    exit 1
fi

# Get AWS Account ID for unique bucket naming
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

if [ -z "$AWS_ACCOUNT_ID" ]; then
    echo -e "${RED}Error: Could not retrieve AWS Account ID${NC}"
    exit 1
fi

# Create unique bucket name
S3_BUCKET="${BUCKET_PREFIX}-${AWS_ACCOUNT_ID}-${AWS_REGION}"

echo -e "${YELLOW}AWS Account ID: ${AWS_ACCOUNT_ID}${NC}"
echo -e "${YELLOW}Region: ${AWS_REGION}${NC}"
echo -e "${YELLOW}S3 Bucket: ${S3_BUCKET}${NC}"
echo -e "${YELLOW}DynamoDB Table: ${DYNAMODB_TABLE}${NC}"
echo ""

# Function to create S3 bucket
create_s3_bucket() {
    echo -e "${BLUE}Creating S3 bucket for Terraform state...${NC}"
    
    if aws s3 ls "s3://$S3_BUCKET" 2>&1 | grep -q 'NoSuchBucket'; then
        # Create bucket
        if [ "$AWS_REGION" = "us-east-1" ]; then
            aws s3api create-bucket --bucket "$S3_BUCKET" --region "$AWS_REGION"
        else
            aws s3api create-bucket --bucket "$S3_BUCKET" --region "$AWS_REGION" \
                --create-bucket-configuration LocationConstraint="$AWS_REGION"
        fi
        
        # Enable versioning
        aws s3api put-bucket-versioning --bucket "$S3_BUCKET" \
            --versioning-configuration Status=Enabled
        
        # Enable server-side encryption
        aws s3api put-bucket-encryption --bucket "$S3_BUCKET" \
            --server-side-encryption-configuration '{
                "Rules": [
                    {
                        "ApplyServerSideEncryptionByDefault": {
                            "SSEAlgorithm": "AES256"
                        }
                    }
                ]
            }'
        
        # Block public access
        aws s3api put-public-access-block --bucket "$S3_BUCKET" \
            --public-access-block-configuration \
            BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
        
        echo -e "${GREEN}✓ S3 bucket created successfully${NC}"
    else
        echo -e "${YELLOW}S3 bucket already exists${NC}"
    fi
}

# Function to create DynamoDB table
create_dynamodb_table() {
    echo -e "${BLUE}Creating DynamoDB table for state locking...${NC}"
    
    if ! aws dynamodb describe-table --table-name "$DYNAMODB_TABLE" --region "$AWS_REGION" &> /dev/null; then
        aws dynamodb create-table \
            --table-name "$DYNAMODB_TABLE" \
            --attribute-definitions AttributeName=LockID,AttributeType=S \
            --key-schema AttributeName=LockID,KeyType=HASH \
            --billing-mode PAY_PER_REQUEST \
            --region "$AWS_REGION"
        
        echo -e "${YELLOW}Waiting for DynamoDB table to be created...${NC}"
        aws dynamodb wait table-exists --table-name "$DYNAMODB_TABLE" --region "$AWS_REGION"
        echo -e "${GREEN}✓ DynamoDB table created successfully${NC}"
    else
        echo -e "${YELLOW}DynamoDB table already exists${NC}"
    fi
}

# Create backend resources
create_s3_bucket
create_dynamodb_table

echo ""
echo -e "${GREEN}Backend setup completed successfully!${NC}"
echo ""
echo -e "${BLUE}Backend Configuration:${NC}"
echo "bucket         = \"$S3_BUCKET\""
echo "key            = \"<environment>/terraform.tfstate\""
echo "region         = \"$AWS_REGION\""
echo "dynamodb_table = \"$DYNAMODB_TABLE\""
echo "encrypt        = true"
echo ""
echo -e "${YELLOW}Save this information - you'll need it for your Terraform backend configuration!${NC}"

# Create a backend configuration template
cat > backend-config.txt << EOF
Backend Configuration for Terraform:

terraform {
  backend "s3" {
    bucket         = "$S3_BUCKET"
    key            = "<environment>/terraform.tfstate"  # Replace <environment> with dev/staging/prod
    region         = "$AWS_REGION"
    dynamodb_table = "$DYNAMODB_TABLE"
    encrypt        = true
  }
}
EOF

echo -e "${GREEN}✓ Backend configuration saved to backend-config.txt${NC}"