# CloudFront S3 News CDN

Production-ready AWS CDK infrastructure for a news website content delivery network using CloudFront and S3 with KMS encryption.

## What This Is

A complete infrastructure solution for delivering news website content globally with:
- **S3** for encrypted content storage
- **CloudFront** CDN for global content delivery
- **KMS** for server-side encryption at rest
- **CloudWatch** for monitoring and alerting

This is designed for news websites serving ~10K daily readers with global distribution needs.

## Architecture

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

## Cost Estimates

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

**Originally created by [InfraTales](https://github.com/InfraTales)**
