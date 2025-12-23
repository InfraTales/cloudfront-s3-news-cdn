#!/bin/bash
# Deploy the CloudFront S3 News CDN stack

set -e

echo "=== CloudFront S3 News CDN Deployment ==="

# Check prerequisites
if ! command -v node &> /dev/null; then
    echo "Error: Node.js is not installed"
    exit 1
fi

if ! command -v aws &> /dev/null; then
    echo "Error: AWS CLI is not installed"
    exit 1
fi

# Get environment from argument or default to 'dev'
ENVIRONMENT=${1:-dev}
echo "Environment: $ENVIRONMENT"

# Verify AWS credentials
echo "Verifying AWS credentials..."
aws sts get-caller-identity > /dev/null || {
    echo "Error: AWS credentials not configured"
    exit 1
}

# Install dependencies if needed
if [ ! -d "node_modules" ]; then
    echo "Installing dependencies..."
    npm install
fi

# Deploy
echo "Deploying stack..."
npx cdk deploy -c environmentSuffix=$ENVIRONMENT --outputs-file cdk-outputs.json --require-approval never

echo ""
echo "=== Deployment Complete ==="
echo ""
echo "Stack outputs saved to cdk-outputs.json"
echo ""
echo "CloudFront Domain:"
cat cdk-outputs.json | jq -r ".TapStack${ENVIRONMENT}.DistributionDomainName${ENVIRONMENT}"
