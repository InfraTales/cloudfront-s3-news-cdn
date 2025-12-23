# Cost Analysis

Detailed cost breakdown for the CloudFront S3 News CDN infrastructure.

## Monthly Cost Summary

### Small Site (~10K daily readers)

| Service | Usage Estimate | USD/month | INR/month |
|---------|---------------|-----------|-----------|
| CloudFront Data Transfer | 100 GB | $8.50 | ₹710 |
| CloudFront Requests | 1M requests | $0.75 | ₹62 |
| S3 Storage | 10 GB | $0.23 | ₹19 |
| S3 Requests | 100K PUT/GET | $0.05 | ₹4 |
| KMS Key | 1 key | $1.00 | ₹84 |
| KMS Requests | 100K | $0.03 | ₹2 |
| CloudWatch Dashboard | 1 dashboard | $3.00 | ₹250 |
| CloudWatch Logs | 1 GB | $0.50 | ₹42 |
| **Total** | | **~$14/month** | **~₹1,170/month** |

### Medium Site (~50K daily readers)

| Service | Usage Estimate | USD/month | INR/month |
|---------|---------------|-----------|-----------|
| CloudFront Data Transfer | 500 GB | $42.50 | ₹3,550 |
| CloudFront Requests | 5M requests | $3.75 | ₹313 |
| S3 Storage | 50 GB | $1.15 | ₹96 |
| S3 Requests | 500K PUT/GET | $0.25 | ₹21 |
| KMS Key | 1 key | $1.00 | ₹84 |
| KMS Requests | 500K | $0.15 | ₹13 |
| CloudWatch Dashboard | 1 dashboard | $3.00 | ₹250 |
| CloudWatch Logs | 5 GB | $2.50 | ₹209 |
| **Total** | | **~$54/month** | **~₹4,500/month** |

### Large Site (~200K daily readers)

| Service | Usage Estimate | USD/month | INR/month |
|---------|---------------|-----------|-----------|
| CloudFront Data Transfer | 2 TB | $170 | ₹14,200 |
| CloudFront Requests | 20M requests | $15 | ₹1,250 |
| S3 Storage | 200 GB | $4.60 | ₹384 |
| S3 Requests | 2M PUT/GET | $1.00 | ₹84 |
| KMS Key | 1 key | $1.00 | ₹84 |
| KMS Requests | 2M | $0.60 | ₹50 |
| CloudWatch Dashboard | 1 dashboard | $3.00 | ₹250 |
| CloudWatch Logs | 20 GB | $10.00 | ₹835 |
| **Total** | | **~$205/month** | **~₹17,100/month** |

## Cost Breakdown by Component

### CloudFront Costs

```
┌─────────────────────────────────────────────────────┐
│              CloudFront Pricing                      │
├─────────────────────────────────────────────────────┤
│ Data Transfer (Price Class 100)                      │
│   First 10 TB/month: $0.085/GB                      │
│   Next 40 TB/month:  $0.080/GB                      │
│                                                      │
│ HTTP/HTTPS Requests                                  │
│   HTTP:  $0.0075 per 10,000 requests               │
│   HTTPS: $0.0100 per 10,000 requests               │
│                                                      │
│ Invalidation Requests                                │
│   First 1,000/month: FREE                           │
│   Additional: $0.005 per path                       │
└─────────────────────────────────────────────────────┘
```

### S3 Costs

```
┌─────────────────────────────────────────────────────┐
│                 S3 Pricing                           │
├─────────────────────────────────────────────────────┤
│ Storage                                              │
│   First 50 TB/month: $0.023/GB                      │
│                                                      │
│ Requests                                             │
│   PUT/COPY/POST/LIST: $0.005 per 1,000             │
│   GET/SELECT:         $0.0004 per 1,000            │
│                                                      │
│ Data Transfer                                        │
│   To CloudFront: FREE                               │
│   To Internet:   $0.09/GB (not used in this setup) │
└─────────────────────────────────────────────────────┘
```

### KMS Costs

```
┌─────────────────────────────────────────────────────┐
│                 KMS Pricing                          │
├─────────────────────────────────────────────────────┤
│ Customer Managed Key: $1.00/month                   │
│ Key Usage:            $0.03 per 10,000 requests    │
│                                                      │
│ Note: Every S3 PUT and GET with KMS encryption     │
│       generates KMS API calls                       │
└─────────────────────────────────────────────────────┘
```

## Cost Optimization Strategies

### 1. Price Class Selection

| Price Class | Coverage | Cost Reduction |
|-------------|----------|----------------|
| 100 | US, Canada, Europe | 30-50% cheaper |
| 200 | + Asia Pacific | 10-20% cheaper |
| All | Global | Full price |

**Recommendation**: Start with Price Class 100 unless you have significant Asia-Pacific traffic.

### 2. Cache Optimization

| Strategy | Impact |
|----------|--------|
| Increase Cache TTL | Fewer origin requests |
| Use Cache-Control headers | Better cache efficiency |
| Compress responses | Lower data transfer costs |

**Example Cache Headers**:
```
Cache-Control: public, max-age=86400  # 24 hours for articles
Cache-Control: public, max-age=604800 # 7 days for images
```

### 3. Log Retention

| Retention | Monthly Cost (1GB logs) |
|-----------|------------------------|
| 30 days | ~$0.50 |
| 90 days | ~$1.50 |
| 365 days | ~$6.00 |

**Recommendation**: 90 days balances analysis needs with cost.

### 4. Reserved Capacity (for large sites)

CloudFront offers Reserved Capacity pricing for high-volume users:
- Commit to 1-year or 3-year terms
- Savings of 20-40% on data transfer
- Minimum commitment: 10 TB/month

## Cost Monitoring

### CloudWatch Cost Alerts

Set up billing alerts to catch unexpected costs:

```bash
aws cloudwatch put-metric-alarm \
  --alarm-name "CloudFront-High-Cost" \
  --metric-name EstimatedCharges \
  --namespace AWS/Billing \
  --statistic Maximum \
  --period 21600 \
  --threshold 50 \
  --comparison-operator GreaterThanThreshold
```

### Cost Allocation Tags

Enable these tags for cost tracking:
- `Environment`: dev/staging/prod
- `Project`: cloudfront-s3-news-cdn
- `CostCenter`: your-cost-center

## Free Tier Considerations

AWS Free Tier includes (first 12 months):
- CloudFront: 1 TB data transfer, 10M requests/month
- S3: 5 GB storage, 20K GET, 2K PUT requests
- KMS: 20K requests/month (always free)
- CloudWatch: 10 metrics, 1M API requests

**Cost during Free Tier**: ~$3-5/month (mainly CloudWatch dashboard)

## Annual Cost Projection

| Site Size | Monthly | Annual (USD) | Annual (INR) |
|-----------|---------|--------------|--------------|
| Small (10K daily) | $14 | $168 | ₹14,000 |
| Medium (50K daily) | $54 | $648 | ₹54,000 |
| Large (200K daily) | $205 | $2,460 | ₹205,000 |

*Prices as of December 2024. Check AWS pricing page for current rates.*
