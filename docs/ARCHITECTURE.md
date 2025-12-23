# Architecture Deep Dive

This document explains the architectural decisions and design rationale for the CloudFront S3 News CDN infrastructure.

## System Overview

```mermaid
graph TB
    subgraph "Global Users"
        U1[Reader - US]
        U2[Reader - EU]
        U3[Reader - Asia]
    end

    subgraph "Edge Layer"
        CF[CloudFront Distribution]
        EP1[Edge POP - US]
        EP2[Edge POP - EU]
        EP3[Edge POP - Asia]
    end

    subgraph "Origin Layer"
        S3[S3 Content Bucket]
        KMS[KMS Encryption Key]
    end

    subgraph "Monitoring"
        CW[CloudWatch Dashboard]
        AL[CloudWatch Alarm]
        LB[Log Bucket]
    end

    U1 --> EP1
    U2 --> EP2
    U3 --> EP3
    EP1 --> CF
    EP2 --> CF
    EP3 --> CF
    CF -->|OAC| S3
    S3 -->|Encrypted with| KMS
    CF -->|Logs| LB
    S3 --> CW
    CF --> CW
    CW --> AL
```

## Design Decisions

### 1. Origin Access Control (OAC) vs Origin Access Identity (OAI)

**Decision**: Use OAC (modern approach)

**Why**:
- OAC supports KMS encryption (OAI doesn't)
- OAC uses SigV4 for better security
- OAC is AWS's recommended approach going forward
- OAI is legacy and being phased out

**Trade-off**: OAC requires explicit bucket policy configuration, but provides stronger security guarantees.

### 2. KMS Encryption vs S3 Managed Keys (SSE-S3)

**Decision**: Use KMS with customer-managed key

**Why**:
- Audit trail via CloudTrail for key usage
- Key rotation is automatic
- Fine-grained access control via key policy
- Compliance requirements often mandate CMK

**Trade-off**: Additional cost (~$1/month for key + per-request charges) but much better security posture.

### 3. Price Class 100 vs All Edge Locations

**Decision**: Use Price Class 100 (US, Canada, Europe only)

**Why**:
- Significantly lower cost (30-50% cheaper)
- Sufficient for most news site audiences
- Can upgrade to higher price class if needed

**Trade-off**: Higher latency for Asia-Pacific and South American users. For global news sites, consider upgrading to Price Class 200 or All.

### 4. Versioning with 30-Day Lifecycle

**Decision**: Enable versioning with 30-day noncurrent version expiration

**Why**:
- Enables rollback for content errors
- Protects against accidental deletion
- 30 days provides reasonable recovery window
- Prevents unlimited storage growth

**Trade-off**: Increased storage costs during the 30-day window, but protection is worth it.

## Data Flow

### Content Publishing Flow

```mermaid
sequenceDiagram
    participant Editor
    participant S3
    participant KMS
    participant CloudFront
    participant Reader

    Editor->>S3: PUT article (with KMS key)
    S3->>KMS: Request encryption
    KMS-->>S3: Encrypted data
    S3-->>Editor: 200 OK

    Note over CloudFront: Cache TTL expires or invalidation

    Reader->>CloudFront: GET article
    CloudFront->>S3: Origin request (via OAC)
    S3->>KMS: Request decryption
    KMS-->>S3: Decrypted data
    S3-->>CloudFront: Article content
    CloudFront-->>Reader: Cached response
```

### Cache Invalidation Flow

```mermaid
sequenceDiagram
    participant Editor
    participant CloudFront
    participant EdgePOP
    participant S3

    Editor->>CloudFront: Create Invalidation
    CloudFront->>EdgePOP: Purge cache (all POPs)
    EdgePOP-->>CloudFront: Purged

    Note over EdgePOP: Next request fetches from origin

    Reader->>EdgePOP: GET updated article
    EdgePOP->>S3: Cache miss - fetch from origin
    S3-->>EdgePOP: Fresh content
    EdgePOP-->>Reader: Updated article
```

## Component Interactions

### IAM Policy Chain

```
CloudFront Service Principal
         │
         ▼
┌─────────────────────────┐
│    S3 Bucket Policy     │
│  AllowCloudFrontAccess  │
└────────────┬────────────┘
             │
             ▼
┌─────────────────────────┐
│    KMS Key Policy       │
│  AllowCloudFrontSSE     │
└─────────────────────────┘
```

The service principal chain ensures:
1. Only CloudFront can access S3 bucket
2. Only CloudFront can use KMS key for decryption
3. Scoped to specific AWS account

## Failure Scenarios

### Scenario 1: S3 Origin Unavailable

**Impact**: New content requests fail; cached content continues to work
**Detection**: CloudWatch error rate alarm triggers
**Mitigation**: CloudFront serves stale content (if configured); custom error pages shown

### Scenario 2: KMS Key Unavailable

**Impact**: Cannot decrypt content from S3
**Detection**: CloudWatch errors in CloudFront
**Mitigation**: Restore KMS key; content in cache continues to work

### Scenario 3: High Error Rate (>5%)

**Impact**: Reader experience degraded
**Detection**: CloudWatch alarm triggers
**Actions**:
1. Check S3 bucket accessibility
2. Verify KMS key permissions
3. Review CloudFront distribution status
4. Check for deployment errors

## Scaling Characteristics

| Dimension | Limit | Scaling Approach |
|-----------|-------|------------------|
| Requests/sec | ~10,000 | CloudFront handles automatically |
| Storage | 5TB | Lifecycle rules manage growth |
| Bandwidth | 40 Gbps | CloudFront edge network |
| Cache invalidations | 3,000/month free | Batch invalidations if needed |

## Security Architecture

```mermaid
graph TB
    subgraph "Public Internet"
        User[User Browser]
    end

    subgraph "CloudFront Edge"
        TLS[TLS 1.2+ Termination]
        CF[CloudFront]
    end

    subgraph "AWS Private Network"
        S3[S3 - No Public Access]
        KMS[KMS - Auto-Rotation]
    end

    User -->|HTTPS only| TLS
    TLS --> CF
    CF -->|SigV4 via OAC| S3
    S3 -->|Encrypt/Decrypt| KMS
```

### Security Controls

1. **Network**: No public S3 access; all traffic via CloudFront
2. **Encryption**: KMS at rest; TLS 1.2+ in transit
3. **Authentication**: OAC with SigV4 signatures
4. **Authorization**: Least-privilege IAM policies
5. **Audit**: CloudTrail for KMS; CloudFront access logs

## Monitoring Strategy

| Metric | Threshold | Action |
|--------|-----------|--------|
| Error Rate | >5% for 10min | Page on-call |
| Cache Hit Ratio | <70% | Review cache headers |
| Latency P99 | >500ms | Check origin health |
| 4xx Errors | Spike >100/min | Check for broken links |
| 5xx Errors | Any | Immediate investigation |
