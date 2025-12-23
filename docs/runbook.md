# Operations Runbook

Operational procedures for managing the CloudFront S3 News CDN infrastructure.

## Daily Operations

### Health Check

Run this daily or set up automated monitoring:

```bash
#!/bin/bash
# health-check.sh

DIST_ID="YOUR_DISTRIBUTION_ID"
BUCKET_NAME="YOUR_BUCKET_NAME"

# Check CloudFront distribution status
echo "=== CloudFront Status ==="
aws cloudfront get-distribution --id $DIST_ID \
  --query "Distribution.Status"

# Check CloudFront error rate (last hour)
echo "=== Error Rate (Last Hour) ==="
aws cloudwatch get-metric-statistics \
  --namespace AWS/CloudFront \
  --metric-name TotalErrorRate \
  --dimensions Name=DistributionId,Value=$DIST_ID \
  --start-time $(date -u -v-1H '+%Y-%m-%dT%H:%M:%SZ') \
  --end-time $(date -u '+%Y-%m-%dT%H:%M:%SZ') \
  --period 3600 \
  --statistics Average

# Check S3 bucket accessibility
echo "=== S3 Bucket Check ==="
aws s3 ls s3://$BUCKET_NAME --summarize
```

### View CloudWatch Dashboard

1. Go to AWS Console → CloudWatch → Dashboards
2. Select `NewsWebsiteMetrics-{environment}`
3. Review key metrics:
   - Request volume (normal baseline?)
   - Error rate (<5%?)
   - Bytes downloaded (within expected range?)

## Content Management

### Publishing New Content

```bash
# Upload single article with KMS encryption
aws s3 cp article.html s3://BUCKET_NAME/articles/2024/article-slug.html \
  --content-type "text/html" \
  --cache-control "public, max-age=3600" \
  --sse aws:kms \
  --sse-kms-key-id alias/news-website-dev

# Upload images
aws s3 cp images/ s3://BUCKET_NAME/images/ \
  --recursive \
  --content-type "image/jpeg" \
  --cache-control "public, max-age=604800" \
  --sse aws:kms \
  --sse-kms-key-id alias/news-website-dev
```

### Bulk Content Upload

```bash
# Sync entire directory
aws s3 sync ./content/ s3://BUCKET_NAME/ \
  --exclude ".DS_Store" \
  --sse aws:kms \
  --sse-kms-key-id alias/news-website-dev
```

### Content Versioning

```bash
# List all versions of a file
aws s3api list-object-versions \
  --bucket BUCKET_NAME \
  --prefix articles/article.html

# Restore previous version
aws s3api copy-object \
  --bucket BUCKET_NAME \
  --copy-source BUCKET_NAME/articles/article.html?versionId=VERSION_ID \
  --key articles/article.html
```

## Cache Management

### Invalidate Specific Paths

```bash
# Single file
aws cloudfront create-invalidation \
  --distribution-id DIST_ID \
  --paths "/articles/breaking-news.html"

# Multiple files
aws cloudfront create-invalidation \
  --distribution-id DIST_ID \
  --paths "/articles/story1.html" "/articles/story2.html"

# All files in directory
aws cloudfront create-invalidation \
  --distribution-id DIST_ID \
  --paths "/articles/*"

# Full cache invalidation (use sparingly - counts against monthly quota)
aws cloudfront create-invalidation \
  --distribution-id DIST_ID \
  --paths "/*"
```

### Check Invalidation Status

```bash
# List recent invalidations
aws cloudfront list-invalidations \
  --distribution-id DIST_ID \
  --max-items 10

# Check specific invalidation
aws cloudfront get-invalidation \
  --distribution-id DIST_ID \
  --id INVALIDATION_ID
```

## Monitoring and Alerting

### Check Alarm Status

```bash
aws cloudwatch describe-alarms \
  --alarm-names "news-website-high-error-rate-dev"
```

### Get Metrics

```bash
# Requests (last 24 hours)
aws cloudwatch get-metric-statistics \
  --namespace AWS/CloudFront \
  --metric-name Requests \
  --dimensions Name=DistributionId,Value=DIST_ID \
  --start-time $(date -u -v-24H '+%Y-%m-%dT%H:%M:%SZ') \
  --end-time $(date -u '+%Y-%m-%dT%H:%M:%SZ') \
  --period 3600 \
  --statistics Sum

# Error rate (last 24 hours)
aws cloudwatch get-metric-statistics \
  --namespace AWS/CloudFront \
  --metric-name TotalErrorRate \
  --dimensions Name=DistributionId,Value=DIST_ID \
  --start-time $(date -u -v-24H '+%Y-%m-%dT%H:%M:%SZ') \
  --end-time $(date -u '+%Y-%m-%dT%H:%M:%SZ') \
  --period 3600 \
  --statistics Average
```

### Analyze Access Logs

```bash
# Download recent logs
aws s3 sync s3://LOGS_BUCKET/cloudfront-logs/ ./logs/ \
  --exclude "*" \
  --include "*.gz"

# Decompress and analyze
gunzip logs/*.gz
cat logs/* | awk '{print $8}' | sort | uniq -c | sort -rn | head -20
```

## Incident Response

### High Error Rate Alert

**Symptoms**: CloudWatch alarm triggers for >5% error rate

**Investigation**:
1. Check CloudFront distribution status
2. Verify S3 bucket is accessible
3. Check KMS key status
4. Review CloudFront logs for error patterns

```bash
# Check distribution
aws cloudfront get-distribution --id DIST_ID

# Test S3 access (from Lambda or EC2 in same region)
aws s3 ls s3://BUCKET_NAME

# Check KMS key
aws kms describe-key --key-id alias/news-website-dev
```

**Resolution**:
- If S3 issue: Check bucket policy, verify bucket exists
- If KMS issue: Verify key policy grants CloudFront access
- If CloudFront issue: Check origin settings, failover if configured

### Origin Unavailable

**Symptoms**: 502/504 errors from CloudFront

**Investigation**:
```bash
# Verify S3 bucket exists and is accessible
aws s3api head-bucket --bucket BUCKET_NAME

# Check for S3 service issues
# Visit https://health.aws.amazon.com/
```

**Resolution**:
1. Verify bucket policy allows CloudFront OAC
2. Check if bucket was accidentally deleted
3. Contact AWS Support if S3 service issue

### KMS Access Denied

**Symptoms**: 403 errors when accessing encrypted content

**Investigation**:
```bash
# Check KMS key policy
aws kms get-key-policy --key-id alias/news-website-dev --policy-name default

# Verify CloudFront service principal in policy
```

**Resolution**:
1. Re-apply CDK stack to restore key policy
2. Manually add CloudFront service principal to key policy

## Maintenance Procedures

### Update CDK Stack

```bash
# Pull latest changes
git pull

# Update dependencies
npm install

# Preview changes
npm run diff

# Deploy updates
npm run deploy
```

### Rotate KMS Key

KMS keys rotate automatically (annually). To force rotation:

```bash
# Enable key rotation (already enabled by default)
aws kms enable-key-rotation --key-id alias/news-website-dev
```

### Clean Up Old Logs

Logs auto-expire after 90 days per lifecycle rule. To manually clean:

```bash
# List old logs
aws s3 ls s3://LOGS_BUCKET/cloudfront-logs/ --recursive | \
  awk '$1 < "2024-01-01" {print $4}'

# Delete specific date range (careful!)
aws s3 rm s3://LOGS_BUCKET/cloudfront-logs/DIST_ID.2023-* --recursive
```

## Disaster Recovery

### Backup Content

```bash
# Full backup to different region
aws s3 sync s3://BUCKET_NAME s3://BACKUP_BUCKET \
  --source-region us-east-1 \
  --region us-west-2
```

### Restore from Backup

```bash
# Restore content
aws s3 sync s3://BACKUP_BUCKET s3://BUCKET_NAME \
  --sse aws:kms \
  --sse-kms-key-id alias/news-website-dev
```

### Rebuild Infrastructure

If stack is corrupted:

```bash
# Destroy and redeploy
npm run destroy
npm run deploy

# Restore content from backup
aws s3 sync s3://BACKUP_BUCKET s3://NEW_BUCKET
```

## Contact Escalation

| Level | Contact | When |
|-------|---------|------|
| L1 | On-call engineer | Any alert |
| L2 | Platform team | >30 min unresolved |
| L3 | AWS Support | Service-level issues |
