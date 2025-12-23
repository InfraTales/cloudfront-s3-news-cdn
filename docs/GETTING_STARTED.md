# Getting Started Guide

Step-by-step instructions to deploy the CloudFront S3 News CDN infrastructure.

## Prerequisites

### Required Software

```bash
# Node.js 18+
node --version  # Should be v18.0.0 or higher

# npm 9+
npm --version   # Should be v9.0.0 or higher

# AWS CLI 2+
aws --version   # Should be aws-cli/2.x.x

# AWS CDK (will be installed as dev dependency)
```

### AWS Account Setup

1. **AWS Account**: Active AWS account with billing enabled
2. **IAM Permissions**: User/role with permissions for:
   - S3 (create buckets, policies)
   - CloudFront (create distributions)
   - KMS (create and manage keys)
   - CloudWatch (dashboards, alarms)
   - IAM (create roles and policies)
   - CloudFormation (deploy stacks)

3. **AWS CLI Configuration**:
```bash
aws configure
# Enter your AWS Access Key ID
# Enter your AWS Secret Access Key
# Enter default region (e.g., us-east-1)
# Enter default output format (json)
```

### Verify AWS Access

```bash
aws sts get-caller-identity
# Should return your account ID and user/role ARN
```

## Installation

### 1. Clone the Repository

```bash
git clone https://github.com/InfraTales/cloudfront-s3-news-cdn.git
cd cloudfront-s3-news-cdn
```

### 2. Install Dependencies

```bash
npm install
```

### 3. Bootstrap CDK (First Time Only)

If this is your first CDK deployment in this AWS account/region:

```bash
npx cdk bootstrap aws://ACCOUNT_ID/REGION
# Example: npx cdk bootstrap aws://123456789012/us-east-1
```

## Configuration

### Environment Variables

Set these environment variables before deployment:

```bash
# Required
export CDK_DEFAULT_ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
export CDK_DEFAULT_REGION=us-east-1

# Optional
export REPOSITORY="cloudfront-s3-news-cdn"
export COMMIT_AUTHOR="your-name"
```

### Context Variables

You can customize the deployment via CDK context:

```bash
# Deploy to different environment
npx cdk deploy -c environmentSuffix=prod

# Available suffixes: dev (default), staging, prod
```

## Deployment

### 1. Preview Changes

```bash
npm run diff
# or
npx cdk diff
```

This shows what resources will be created/modified.

### 2. Deploy the Stack

```bash
npm run deploy
# or
npx cdk deploy --outputs-file cdk-outputs.json
```

**Expected output**:
```
TapStackdev: deploying...
TapStackdev: creating CloudFormation changeset...

 ✅  TapStackdev

Outputs:
TapStackdev.WebsiteBucketNamedev = news-website-content-dev-123456789012
TapStackdev.DistributionIddev = E1234567890ABC
TapStackdev.DistributionDomainNamedev = d1234567890.cloudfront.net
TapStackdev.KMSKeyIddev = 12345678-1234-1234-1234-123456789012
```

### 3. Verify Deployment

```bash
# Check S3 bucket exists
aws s3 ls | grep news-website

# Check CloudFront distribution status
aws cloudfront list-distributions --query "DistributionList.Items[?Comment=='News website distribution - dev'].Status"
```

## Testing

### Run Unit Tests

```bash
npm test
# or
npm run test:unit
```

### Run Integration Tests

Integration tests require a deployed stack:

```bash
# Set environment suffix if not using 'dev'
export ENVIRONMENT_SUFFIX=dev

# Run integration tests
npm run test:integration
```

## Usage

### Upload Content

```bash
# Get bucket name from deployment outputs
BUCKET_NAME=$(cat cdk-outputs.json | jq -r '.TapStackdev.WebsiteBucketNamedev')

# Upload an article
aws s3 cp article.html s3://$BUCKET_NAME/articles/article.html \
  --content-type "text/html" \
  --sse aws:kms \
  --sse-kms-key-id alias/news-website-dev
```

### Access Content

```bash
# Get CloudFront domain from deployment outputs
DOMAIN=$(cat cdk-outputs.json | jq -r '.TapStackdev.DistributionDomainNamedev')

# Access content via CloudFront
curl https://$DOMAIN/articles/article.html
```

### Invalidate Cache

```bash
# Get distribution ID
DIST_ID=$(cat cdk-outputs.json | jq -r '.TapStackdev.DistributionIddev')

# Invalidate specific path
aws cloudfront create-invalidation \
  --distribution-id $DIST_ID \
  --paths "/articles/article.html"

# Invalidate all paths
aws cloudfront create-invalidation \
  --distribution-id $DIST_ID \
  --paths "/*"
```

## Multi-Environment Setup

### Development Environment

```bash
npx cdk deploy -c environmentSuffix=dev
```

### Staging Environment

```bash
npx cdk deploy -c environmentSuffix=staging
```

### Production Environment

```bash
npx cdk deploy -c environmentSuffix=prod
```

Each environment creates isolated resources with the environment suffix in resource names.

## Cleanup

### Destroy the Stack

```bash
npm run destroy
# or
npx cdk destroy
```

**Note**: All resources including S3 buckets will be deleted (RemovalPolicy.DESTROY).

### Manual Cleanup (if needed)

If automatic deletion fails:

```bash
# Empty and delete S3 buckets
aws s3 rm s3://news-website-content-dev-ACCOUNT_ID --recursive
aws s3 rb s3://news-website-content-dev-ACCOUNT_ID

aws s3 rm s3://news-website-logs-dev-ACCOUNT_ID --recursive
aws s3 rb s3://news-website-logs-dev-ACCOUNT_ID

# Delete CloudFormation stack
aws cloudformation delete-stack --stack-name TapStackdev
```

## Troubleshooting

### Common Issues

**CDK Bootstrap Error**:
```
Error: This stack uses assets, so the toolkit stack must be deployed
```
Solution: Run `npx cdk bootstrap` first.

**Permission Denied**:
```
Error: User is not authorized to perform: cloudformation:CreateStack
```
Solution: Ensure your IAM user/role has sufficient permissions.

**Bucket Already Exists**:
```
Error: news-website-content-dev-123456789012 already exists
```
Solution: Either delete the existing bucket or use a different environment suffix.

### Getting Help

- Check [troubleshooting.md](troubleshooting.md) for detailed solutions
- Check [runbook.md](runbook.md) for operational procedures
- Open an issue on GitHub
