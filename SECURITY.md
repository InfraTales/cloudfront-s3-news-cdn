# Security Policy

## Supported Versions

| Version | Supported          |
| ------- | ------------------ |
| 1.x.x   | :white_check_mark: |
| < 1.0   | :x:                |

## Reporting a Vulnerability

**Please do not report security vulnerabilities through public GitHub issues.**

Instead, please report them via email to: security@infratales.com

You should receive a response within 48 hours. If for some reason you do not, please follow up via email to ensure we received your original message.

Please include:

- Type of issue (e.g., misconfiguration, data exposure, etc.)
- Full paths of source file(s) related to the issue
- The location of the affected source code (tag/branch/commit)
- Any special configuration required to reproduce
- Step-by-step instructions to reproduce
- Impact of the issue

## Security Best Practices

When deploying this infrastructure:

### AWS Credentials

- **Never commit AWS credentials** to the repository
- Use IAM roles with least-privilege permissions
- Enable MFA for AWS console access
- Rotate access keys regularly
- Use AWS Secrets Manager for sensitive data

### Infrastructure Security

- **S3**: All buckets have public access blocked
- **Encryption**: KMS encryption at rest for all content
- **CloudFront**: HTTPS redirect enforced, TLS 1.2+
- **IAM**: Least-privilege policies using service principals
- **Logging**: CloudFront access logs retained for 90 days

### Deployment Security

- **Development**: Use separate AWS accounts from production
- **Testing**: Never use production data in test environments
- **Secrets**: Use environment variables or AWS Secrets Manager
- **Access**: Implement least-privilege IAM policies

### Security Checklist

Before deploying to production:

- [ ] Enable CloudTrail for audit logging
- [ ] Configure AWS Config for compliance monitoring
- [ ] Review IAM policies for least privilege
- [ ] Verify encryption is enabled for all buckets
- [ ] Configure backup and disaster recovery
- [ ] Set up monitoring and alerting
- [ ] Document security procedures

### Known Considerations

#### S3 Bucket Access

- Uses Origin Access Control (OAC) for CloudFront
- No direct public access to S3
- All content served through CloudFront only

#### KMS Key Access

- CloudFront service principal has decrypt permissions
- Key rotation enabled
- Scoped to specific distribution ARN pattern

#### CloudFront Security

- TLS 1.2 minimum protocol version
- HTTPS redirect enforced
- Custom error pages configured

## Responsible Disclosure

We follow responsible disclosure:

1. Report received and acknowledged within 48 hours
2. Issue investigated and confirmed
3. Patch developed and tested
4. Security advisory drafted
5. Patch released with security advisory
6. Public disclosure after users have time to update

## Security Updates

Security updates will be announced via:
- GitHub Security Advisories
- Repository releases page

## Questions

If you have questions about this security policy, please open a GitHub Discussion or contact the maintainers.

## Attribution

This security policy is based on best practices from:
- [OWASP](https://owasp.org/)
- [AWS Security Best Practices](https://aws.amazon.com/security/best-practices/)
