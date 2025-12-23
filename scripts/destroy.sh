#!/bin/bash
# Destroy the CloudFront S3 News CDN stack

set -e

echo "=== CloudFront S3 News CDN Cleanup ==="

# Get environment from argument or default to 'dev'
ENVIRONMENT=${1:-dev}
echo "Environment: $ENVIRONMENT"

read -p "Are you sure you want to destroy the $ENVIRONMENT stack? (y/N) " confirm
if [[ $confirm != [yY] ]]; then
    echo "Cancelled"
    exit 0
fi

echo "Destroying stack..."
npx cdk destroy -c environmentSuffix=$ENVIRONMENT --force

echo ""
echo "=== Cleanup Complete ==="
