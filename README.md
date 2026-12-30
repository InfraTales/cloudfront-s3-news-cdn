# CloudFront S3 News CDN

AWS CDK **reference architecture** for a static-content delivery network (framed here as a news site, but it is generic static content — there are no news-specific features such as paywall signed URLs) using CloudFront and S3 with KMS encryption. Review and adapt it before production use; it is not a turnkey production service.

## What This Is

A complete infrastructure solution for delivering news website content globally with:
- **S3** for encrypted content storage
- **CloudFront** CDN for global content delivery
- **KMS** for server-side encryption at rest
- **CloudWatch** for monitoring and alerting

This is designed for news websites serving ~10K daily readers with global distribution needs.

## Architecture

```mermaid
graph TB
    Users[Global readers] --> CF[CloudFront distribution<br/>HTTPS TLS 1.2+, compression, Price Class 100]
    CF -->|Origin Access Control, SigV4| S3[S3 content bucket<br/>KMS-encrypted, versioned, public access blocked]
    S3 -.-> KMS[KMS key<br/>auto-rotation]
    CF -.-> Logs[S3 log bucket<br/>90-day retention]
    CF -.-> CW[CloudWatch dashboard + alarms]
```

Source diagrams: [`diagrams/architecture.mmd`](diagrams/architecture.mmd) and [`diagrams/data-flow.mmd`](diagrams/data-flow.mmd).

```
                                    ┌─────────────────────┐
                                    │   Global Readers    │
                                    │  (10K daily users)  │
                                    └──────────┬──────────┘
                                               │
                                               ▼
                              ┌────────────────────────────────┐
                              │     CloudFront Distribution    │
                              │  • HTTPS redirect (TLS 1.2+)   │
                              │  • Caching optimized           │
                              │  • Compression enabled         │
                              │  • Price Class 100             │
                              └────────────────┬───────────────┘
                                               │ OAC (Origin Access Control)
                                               ▼
┌──────────────────────┐      ┌────────────────────────────────┐      ┌──────────────────────┐
│   CloudWatch Logs    │◄─────│        S3 Content Bucket       │◄─────│       KMS Key        │
│  (90-day retention)  │      │  • Versioning enabled          │      │  • Auto-rotation     │
└──────────────────────┘      │  • 30-day version lifecycle    │      │  • CloudFront access │
                              │  • Public access blocked       │      └──────────────────────┘
                              └────────────────────────────────┘
                                               │
                                               ▼
                              ┌────────────────────────────────┐
                              │      CloudWatch Dashboard      │
                              │  • Request metrics             │
                              │  • Error rate monitoring       │
                              │  • Bandwidth tracking          │
                              └────────────────────────────────┘
```

## Quick Start

```bash
# Prerequisites: Node.js 18+, AWS CLI configured

# Clone and install
git clone https://github.com/InfraTales/cloudfront-s3-news-cdn.git
cd cloudfront-s3-news-cdn
npm install

# Deploy (creates stack in your AWS account)
npm run deploy

# Run tests
npm test
```

## Cost Estimates (illustrative)

Modelled estimates for illustration, not a measured bill — re-price for your traffic, Regions and current AWS pricing before budgeting.

**Monthly costs for ~10K daily readers (estimated 1M requests/month):**

| Service | Usage | Cost (USD) | Cost (INR) |
|---------|-------|------------|------------|
| CloudFront | 1M requests + 100GB data | ~$10-15 | ~₹800-1,250 |
| S3 Storage | 10GB content | ~$0.25 | ~₹20 |
| S3 Requests | 100K requests | ~$0.05 | ~₹4 |
| KMS | Key + 100K requests | ~$1.05 | ~₹85 |
| CloudWatch | Dashboard + Logs | ~$3 | ~₹250 |
| **Total** | | **~$15-20/month** | **~₹1,250-1,650/month** |

*Costs vary by region and actual usage. Price Class 100 (US, Canada, Europe) keeps CDN costs lower.*

## Trade-offs and Limitations

### What This Does Well
- Global content delivery with low latency
- Strong encryption at rest (KMS)
- Automatic cache invalidation support
- Cost-effective for moderate traffic

### What This Doesn't Do
- No custom domain support (add Route 53 + ACM for that)
- No WAF integration (add separately for DDoS protection)
- No multi-region replication (S3 is single region)
- No real-time log analysis (logs go to S3, not real-time)
- No paywall/signed-URL support, so "news" here means public static articles/assets

### Failure modes to plan for

- **Stale content:** CloudFront caching means updates are not instant; you need a cache-invalidation step in your publish flow (invalidations also have cost/limits at volume).
- **Origin failure:** S3 is single-Region in this design, so there is no origin failover — a Regional S3/CloudFront issue takes the site down until it recovers.
- **KMS dependency:** if the KMS key policy or rotation is misconfigured, CloudFront origin fetches fail even though objects exist in S3; test key-policy changes carefully.
- **Cache-key mistakes** can serve the wrong variant to readers; keep the cache policy as simple as your content allows.

### When to Use This
- News websites with moderate traffic (up to 100K daily users)
- Static content delivery (articles, images, assets)
- Content requiring encryption at rest
- Global audience needing CDN

### When NOT to Use This
- High-traffic sites (>1M daily users) - needs more sophisticated caching
- Dynamic content requiring server-side processing
- Real-time content updates (use WebSockets instead)
- Compliance requiring multi-region redundancy

## Project Structure

```
cloudfront-s3-news-cdn/
├── src/
│   ├── main.mjs          # CDK app entry point
│   └── tap-stack.mjs     # Main infrastructure stack
├── tests/
│   ├── unit/             # Unit tests
│   └── integration/      # Integration tests
├── docs/
│   ├── ARCHITECTURE.md   # Detailed architecture
│   ├── COMPONENTS.md     # Component documentation
│   ├── COST_ANALYSIS.md  # Cost breakdown
│   ├── GETTING_STARTED.md# Setup guide
│   ├── runbook.md        # Operations guide
│   └── troubleshooting.md# Common issues
├── diagrams/             # Architecture diagrams
├── scripts/              # Deployment scripts
└── examples/             # Usage examples
```

## Documentation

- [Architecture Deep Dive](docs/ARCHITECTURE.md)
- [Component Reference](docs/COMPONENTS.md)
- [Cost Analysis](docs/COST_ANALYSIS.md)
- [Getting Started Guide](docs/GETTING_STARTED.md)
- [Operations Runbook](docs/runbook.md)
- [Troubleshooting Guide](docs/troubleshooting.md)

## AWS Services Used

| Service | Purpose |
|---------|---------|
| **S3** | Content storage with versioning |
| **CloudFront** | Global CDN with caching |
| **KMS** | Encryption key management |
| **IAM** | Service principal policies |
| **CloudWatch** | Monitoring and alerting |

## Security Features

- KMS encryption at rest with automatic key rotation
- Origin Access Control (OAC) - modern replacement for OAI
- S3 public access completely blocked
- TLS 1.2+ enforced on CloudFront
- Least-privilege IAM policies

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## License

See [LICENSE](LICENSE) for details.

---

Built by [Rahul Ladumor](https://rahulladumor.com) · Part of the [InfraTales](https://github.com/InfraTales) collection of AWS reference architectures.
