# Troubleshooting Guide

Solutions for common issues with the CloudFront S3 News CDN infrastructure.

## Deployment Issues

### CDK Bootstrap Required

**Error**:
```
Error: This stack uses assets, so the toolkit stack must be deployed to the environment
```

**Cause**: CDK hasn't been bootstrapped in this AWS account/region.

**Solution**:
```bash
npx cdk bootstrap aws://ACCOUNT_ID/REGION
# Example: npx cdk bootstrap aws://123456789012/us-east-1
```

### S3 Bucket Name Already Exists

**Error**:
```
Error: news-website-content-dev-123456789012 already exists in stack
```

**Cause**: Bucket names are globally unique. This bucket may exist from a previous deployment.

**Solution**:
1. Delete the existing bucket:
```bash
aws s3 rm s3://news-website-content-dev-ACCOUNT --recursive
aws s3 rb s3://news-website-content-dev-ACCOUNT
```

2. Or use a different environment suffix:
```bash
npx cdk deploy -c environmentSuffix=staging
```

### IAM Permission Denied

**Error**:
```
User: arn:aws:iam::ACCOUNT:user/USERNAME is not authorized to perform: cloudformation:CreateStack
```

**Cause**: IAM user lacks necessary permissions.

**Solution**:
Attach these managed policies to your IAM user/role:
- `AWSCloudFormationFullAccess`
- `AmazonS3FullAccess`
- `CloudFrontFullAccess`
- `AWSKeyManagementServicePowerUser`
- `CloudWatchFullAccess`
- `IAMFullAccess`

Or use `AdministratorAccess` for development (not recommended for production).

### CloudFormation Stack Stuck in DELETE_FAILED

**Error**:
```
Stack is in DELETE_FAILED state and can not be updated
```

**Cause**: Some resources couldn't be deleted, usually S3 buckets with content.

**Solution**:
```bash
# 1. Empty the buckets
aws s3 rm s3://news-website-content-dev-ACCOUNT --recursive
aws s3 rm s3://news-website-logs-dev-ACCOUNT --recursive

# 2. Delete the stack
aws cloudformation delete-stack --stack-name TapStackdev

# 3. Wait for deletion
aws cloudformation wait stack-delete-complete --stack-name TapStackdev

# 4. Redeploy
npm run deploy
```

## Access Issues

### 403 Forbidden from CloudFront

**Error**: Accessing content returns 403 Forbidden.

**Possible Causes**:

1. **Object doesn't exist**: S3 returns 403 instead of 404 for security.
```bash
# Verify object exists
aws s3 ls s3://BUCKET_NAME/path/to/file.html
```

2. **Bucket policy missing CloudFront access**:
```bash
# Check bucket policy
aws s3api get-bucket-policy --bucket BUCKET_NAME
# Should include cloudfront.amazonaws.com service principal
```

3. **KMS key doesn't allow CloudFront**:
```bash
# Check key policy
aws kms get-key-policy --key-id alias/news-website-dev --policy-name default
# Should include cloudfront.amazonaws.com service principal
```

**Solution**: Re-deploy the CDK stack to restore proper configurations:
```bash
npm run deploy
```

### 502 Bad Gateway

**Error**: CloudFront returns 502 Bad Gateway.

**Cause**: CloudFront cannot connect to the S3 origin.

**Investigation**:
```bash
# Check distribution origin settings
aws cloudfront get-distribution --id DIST_ID \
  --query "Distribution.DistributionConfig.Origins"

# Verify S3 bucket exists
aws s3api head-bucket --bucket BUCKET_NAME
```

**Solutions**:
1. Verify the S3 bucket exists in the expected region
2. Check the Origin Access Control is correctly configured
3. Re-deploy the stack if origin settings are corrupted

### 504 Gateway Timeout

**Error**: CloudFront returns 504 Gateway Timeout.

**Cause**: S3 is taking too long to respond (rare for S3).

**Investigation**:
```bash
# Check S3 service health
# Visit: https://health.aws.amazon.com/

# Try direct S3 access (if you have permissions)
time aws s3 cp s3://BUCKET_NAME/test.html -
```

**Solutions**:
1. Check AWS Service Health Dashboard for S3 issues
2. Contact AWS Support if persistent

## Content Issues

### Content Not Updating After Upload

**Error**: New content uploaded to S3 but old content still served.

**Cause**: CloudFront is serving cached content.

**Solutions**:

1. **Wait for TTL expiration** (if acceptable):
   - Default TTL varies by Cache Policy
   - CACHING_OPTIMIZED uses origin Cache-Control headers

2. **Invalidate the cache**:
```bash
aws cloudfront create-invalidation \
  --distribution-id DIST_ID \
  --paths "/path/to/updated/file.html"
```

3. **Set appropriate Cache-Control on upload**:
```bash
aws s3 cp file.html s3://BUCKET/path/ \
  --cache-control "public, max-age=300"  # 5 minutes
```

### Missing Content Type

**Error**: Files download instead of displaying in browser.

**Cause**: Content-Type header not set correctly.

**Solution**: Set Content-Type on upload:
```bash
aws s3 cp file.html s3://BUCKET/path/ \
  --content-type "text/html"

aws s3 cp image.jpg s3://BUCKET/images/ \
  --content-type "image/jpeg"
```

### Object Accidentally Deleted

**Error**: Critical content was deleted.

**Recovery** (using versioning):
```bash
# List versions
aws s3api list-object-versions \
  --bucket BUCKET_NAME \
  --prefix path/to/deleted-file.html

# Find the version before deletion (not a delete marker)
# Restore by copying the old version
aws s3api copy-object \
  --bucket BUCKET_NAME \
  --copy-source "BUCKET_NAME/path/to/file.html?versionId=VERSION_ID" \
  --key path/to/file.html
```

## Monitoring Issues

### CloudWatch Alarm Not Triggering

**Error**: High error rate but no alarm.

**Investigation**:
```bash
# Check alarm configuration
aws cloudwatch describe-alarms \
  --alarm-names "news-website-high-error-rate-dev"

# Verify metrics are being collected
aws cloudwatch get-metric-statistics \
  --namespace AWS/CloudFront \
  --metric-name TotalErrorRate \
  --dimensions Name=DistributionId,Value=DIST_ID \
  --start-time $(date -u -v-1H '+%Y-%m-%dT%H:%M:%SZ') \
  --end-time $(date -u '+%Y-%m-%dT%H:%M:%SZ') \
  --period 300 \
  --statistics Average
```

**Solutions**:
1. Verify alarm threshold is appropriate (default 5%)
2. Check if `treatMissingData` is set to `NOT_BREACHING`
3. Ensure CloudFront is generating metrics (requires traffic)

### Dashboard Shows No Data

**Error**: CloudWatch dashboard widgets show "No data".

**Causes**:
1. No traffic to generate metrics
2. Dashboard looking at wrong distribution
3. Time range doesn't have data

**Solutions**:
```bash
# Generate some traffic
curl https://CLOUDFRONT_DOMAIN/index.html

# Wait 5-10 minutes for metrics to appear
```

## Test Issues

### Unit Tests Failing

**Error**: Jest tests fail with import errors.

**Cause**: ES Modules require special Jest configuration.

**Solution**: Run tests with experimental flag:
```bash
node --experimental-vm-modules node_modules/jest/bin/jest.js
# or use the npm script
npm test
```

### Integration Tests Can't Find Outputs

**Error**:
```
Failed to load deployment outputs from both sources
```

**Cause**: Integration tests need deployment outputs to know which resources to test.

**Solution**:
```bash
# Deploy first
npm run deploy

# Ensure outputs file exists
cat cdk-outputs.json

# Then run integration tests
npm run test:integration
```

## Performance Issues

### Slow Content Delivery

**Symptoms**: High latency for content requests.

**Investigation**:
```bash
# Check CloudFront metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/CloudFront \
  --metric-name OriginLatency \
  --dimensions Name=DistributionId,Value=DIST_ID \
  --start-time $(date -u -v-1H '+%Y-%m-%dT%H:%M:%SZ') \
  --end-time $(date -u '+%Y-%m-%dT%H:%M:%SZ') \
  --period 300 \
  --statistics Average
```

**Solutions**:
1. **Check Price Class**: Price Class 100 has fewer edge locations
2. **Improve caching**: Use longer Cache-Control max-age
3. **Enable compression**: Already enabled by default
4. **Optimize content**: Compress images, minify HTML/CSS/JS

### High Origin Requests

**Symptoms**: S3 requests higher than expected (low cache hit ratio).

**Investigation**:
```bash
# Check cache hit ratio in CloudFront console
# Or analyze access logs for x-edge-result-type
```

**Solutions**:
1. Use cache-friendly URLs (avoid query strings if not needed)
2. Set appropriate Cache-Control headers
3. Use CloudFront cache key policy

## Cost Issues

### Unexpected High Costs

**Investigation**:
```bash
# Check CloudFront usage
aws cloudwatch get-metric-statistics \
  --namespace AWS/CloudFront \
  --metric-name BytesDownloaded \
  --dimensions Name=DistributionId,Value=DIST_ID \
  --start-time $(date -u -v-30D '+%Y-%m-%dT%H:%M:%SZ') \
  --end-time $(date -u '+%Y-%m-%dT%H:%M:%SZ') \
  --period 86400 \
  --statistics Sum
```

**Solutions**:
1. Check for traffic spikes (attack or viral content?)
2. Review invalidation count (>1000/month incurs charges)
3. Check S3 storage (versioning keeps old versions)
4. Consider Price Class 100 if not already using it

## Getting More Help

If issues persist:

1. **Check AWS Service Health**: https://health.aws.amazon.com/
2. **Search AWS re:Post**: https://repost.aws/
3. **Open GitHub Issue**: Include stack trace and CDK version
4. **AWS Support**: For production issues (requires support plan)
