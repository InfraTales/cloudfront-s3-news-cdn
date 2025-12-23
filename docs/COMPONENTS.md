# Component Reference

Detailed documentation for each infrastructure component in the CloudFront S3 News CDN stack.

## KMS Encryption Key

### Purpose
Provides server-side encryption for all content stored in S3.

### Configuration

```javascript
const encryptionKey = new kms.Key(this, 'NewsEncryptionKey', {
  enableKeyRotation: true,
  description: 'KMS key for news website content encryption',
  alias: 'alias/news-website-${environment}',
  removalPolicy: RemovalPolicy.DESTROY,
});
```

### Properties

| Property | Value | Rationale |
|----------|-------|-----------|
| `enableKeyRotation` | `true` | AWS automatically rotates key annually |
| `removalPolicy` | `DESTROY` | Allows clean teardown in non-prod |

### Key Policy

CloudFront service principal is granted:
- `kms:Decrypt` - Read encrypted content
- `kms:Encrypt` - Write encrypted content
- `kms:GenerateDataKey` - Create data keys for envelope encryption

### Trade-offs

**Pros**:
- Audit trail via CloudTrail
- Automatic key rotation
- Fine-grained access control

**Cons**:
- ~$1/month + per-request charges
- Adds latency (~5-10ms) for encryption operations

---

## S3 Content Bucket

### Purpose
Stores all news website content (articles, images, assets) with encryption.

### Configuration

```javascript
const websiteBucket = new s3.Bucket(this, 'NewsWebsiteBucket', {
  bucketName: 'news-website-content-${environment}-${account}',
  encryption: s3.BucketEncryption.KMS,
  encryptionKey: encryptionKey,
  blockPublicAccess: s3.BlockPublicAccess.BLOCK_ALL,
  versioned: true,
  lifecycleRules: [{
    id: 'DeleteOldVersions',
    noncurrentVersionExpiration: Duration.days(30),
  }],
});
```

### Properties

| Property | Value | Rationale |
|----------|-------|-----------|
| `encryption` | `KMS` | Strong encryption with audit trail |
| `blockPublicAccess` | `BLOCK_ALL` | Zero direct public access |
| `versioned` | `true` | Enables rollback and recovery |
| `autoDeleteObjects` | `true` | Clean teardown in non-prod |

### Lifecycle Rules

| Rule | Action | Rationale |
|------|--------|-----------|
| Delete old versions | 30 days | Prevent storage bloat while allowing recovery |

### Trade-offs

**Pros**:
- Strong security posture
- Version history for recovery
- Automatic old version cleanup

**Cons**:
- Cannot serve content directly (CloudFront required)
- Storage costs for 30-day version retention

---

## S3 Log Bucket

### Purpose
Stores CloudFront access logs for analysis and compliance.

### Configuration

```javascript
const logBucket = new s3.Bucket(this, 'NewsWebsiteLogBucket', {
  bucketName: 'news-website-logs-${environment}-${account}',
  objectOwnership: s3.ObjectOwnership.BUCKET_OWNER_PREFERRED,
  lifecycleRules: [{
    id: 'DeleteLogs',
    expiration: Duration.days(90),
  }],
});
```

### Properties

| Property | Value | Rationale |
|----------|-------|-----------|
| `objectOwnership` | `BUCKET_OWNER_PREFERRED` | Required for CloudFront logging |
| `blockPublicAcls` | `false` | CloudFront needs ACL write access |
| `lifecycleExpiration` | `90 days` | Balance between analysis needs and cost |

### Trade-offs

**Pros**:
- Full access log history
- Supports compliance requirements
- Enables traffic analysis

**Cons**:
- Storage costs for 90-day retention
- Logs not real-time (batch delivery)

---

## CloudFront Distribution

### Purpose
Global CDN for content delivery with caching and HTTPS termination.

### Configuration

```javascript
const distribution = new cloudfront.Distribution(this, 'NewsDistribution', {
  defaultBehavior: {
    origin: S3BucketOrigin.withOriginAccessControl(websiteBucket),
    viewerProtocolPolicy: ViewerProtocolPolicy.REDIRECT_TO_HTTPS,
    cachePolicy: CachePolicy.CACHING_OPTIMIZED,
    compress: true,
  },
  minimumProtocolVersion: SecurityPolicyProtocol.TLS_V1_2_2021,
  priceClass: PriceClass.PRICE_CLASS_100,
});
```

### Behaviors

| Path | Cache Policy | Purpose |
|------|-------------|---------|
| `/*` (default) | `CACHING_OPTIMIZED` | Static content with aggressive caching |
| `/api/*` | `CACHING_DISABLED` | API-like paths without caching |

### Error Responses

| HTTP Status | Response | TTL |
|-------------|----------|-----|
| 403 | `/404.html` (404) | 5 minutes |
| 404 | `/404.html` | 5 minutes |

### Properties

| Property | Value | Rationale |
|----------|-------|-----------|
| `viewerProtocolPolicy` | `REDIRECT_TO_HTTPS` | Security best practice |
| `compress` | `true` | Reduces bandwidth, improves speed |
| `priceClass` | `PRICE_CLASS_100` | Cost-effective for US/EU audience |
| `minimumProtocolVersion` | `TLS_V1_2_2021` | Modern TLS only |

### Trade-offs

**Pros**:
- Global edge network
- Automatic scaling
- Built-in DDoS protection

**Cons**:
- Cache invalidation takes time (seconds to minutes)
- Price Class 100 limits Asia-Pacific performance

---

## CloudWatch Dashboard

### Purpose
Centralized monitoring of CDN performance and health.

### Widgets

| Widget | Metric | Purpose |
|--------|--------|---------|
| CloudFront Requests | `Requests` (Sum) | Traffic volume |
| Error Rate | `TotalErrorRate` (Avg) | Health indicator |
| Bytes Downloaded | `BytesDownloaded` (Sum) | Bandwidth usage |
| S3 Bucket Requests | `AllRequests` (Sum) | Origin load |

### Configuration

```javascript
const dashboard = new cloudwatch.Dashboard(this, 'NewsWebsiteDashboard', {
  dashboardName: 'NewsWebsiteMetrics-${environment}',
});
```

---

## CloudWatch Alarm

### Purpose
Alerts when error rate exceeds threshold.

### Configuration

```javascript
new cloudwatch.Alarm(this, 'HighErrorRateAlarm', {
  metric: errorRateMetric,
  threshold: 5,
  evaluationPeriods: 2,
  treatMissingData: TreatMissingData.NOT_BREACHING,
});
```

### Properties

| Property | Value | Rationale |
|----------|-------|-----------|
| `threshold` | `5%` | Significant degradation indicator |
| `evaluationPeriods` | `2` | Prevents false alarms from spikes |
| `treatMissingData` | `NOT_BREACHING` | No alarm during zero traffic |

### Trade-offs

**Pros**:
- Proactive issue detection
- Configurable thresholds

**Cons**:
- 5% threshold may miss gradual degradation
- No automatic remediation (requires human response)

---

## Origin Access Control (OAC)

### Purpose
Secure connection between CloudFront and S3 without public bucket access.

### Configuration

```javascript
const originAccessControl = new cloudfront.S3OriginAccessControl(this, 'NewsOAC', {
  description: 'OAC for news website',
});
```

### Properties

| Property | Value | Rationale |
|----------|-------|-----------|
| `signingProtocol` | `sigv4` | Modern AWS signature |
| `signingBehavior` | `always` | Sign all requests |
| `originType` | `s3` | S3-specific OAC |

### Trade-offs

**Pros**:
- Works with KMS encryption
- Uses modern SigV4 authentication
- AWS recommended approach

**Cons**:
- Requires explicit bucket policy
- More complex than OAI setup

---

## Stack Outputs

| Output | Value | Purpose |
|--------|-------|---------|
| `WebsiteBucketName` | Bucket name | For content uploads |
| `DistributionId` | Distribution ID | For cache invalidation |
| `DistributionDomainName` | CloudFront domain | For accessing content |
| `KMSKeyId` | KMS key ID | For encryption operations |
