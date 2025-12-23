# Contributing to CloudFront S3 News CDN

Thank you for your interest in contributing! This is an educational project designed to help people learn about cloud infrastructure and content delivery.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [How Can I Contribute?](#how-can-i-contribute)
- [Development Setup](#development-setup)
- [Coding Standards](#coding-standards)
- [Pull Request Process](#pull-request-process)
- [Community](#community)

## Code of Conduct

### Our Pledge

This is a welcoming learning environment. We pledge to:
- Be respectful and inclusive
- Welcome beginners and their questions
- Provide constructive feedback
- Focus on what's best for the community

### Unacceptable Behavior

- Harassment or discrimination
- Trolling or insulting comments
- Publishing others' private information
- Other unprofessional conduct

## How Can I Contribute?

### Reporting Bugs

Found a bug? Help us fix it:

1. **Check existing issues** - Someone may have already reported it
2. **Create a new issue** with:
   - Clear title and description
   - Steps to reproduce
   - Expected vs actual behavior
   - Environment details (Node version, AWS region, etc.)

### Suggesting Enhancements

Have an idea? We'd love to hear it:

1. **Check existing discussions** - It might already be planned
2. **Open a discussion** to talk about it
3. **Explain**:
   - What problem does it solve?
   - Who benefits from it?
   - Is it a breaking change?

### Improving Documentation

Documentation improvements are always welcome:

- Fix typos or unclear explanations
- Add more examples
- Create tutorials
- Improve diagrams

## Development Setup

### Prerequisites

```bash
# Required
node >= 18.0.0
npm >= 9.0.0
aws-cdk >= 2.0.0
aws-cli >= 2.0

# AWS credentials configured
aws configure
```

### Setup Steps

1. **Fork and clone the repository**
   ```bash
   git clone https://github.com/YOUR_USERNAME/cloudfront-s3-news-cdn.git
   cd cloudfront-s3-news-cdn
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Run tests**
   ```bash
   npm test
   ```

4. **Create a branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```

## Coding Standards

### JavaScript Style

We use ES Modules (.mjs files):

```javascript
// Good: Use descriptive names
const websiteBucket = new s3.Bucket(this, 'WebsiteBucket', {
  bucketName: `news-website-content-${environmentSuffix}`,
  encryption: s3.BucketEncryption.KMS,
});

// Bad: Cryptic names
const b = new s3.Bucket(this, 'b1', {
  bucketName: 'bucket1',
});
```

### Infrastructure Guidelines

1. **Resource Naming**: Use kebab-case with environment suffix
2. **Tagging**: Always tag resources with Environment, Project
3. **Security**: Enable encryption, block public access by default
4. **Cost**: Use appropriate price classes and lifecycle rules

## Pull Request Process

### Before Submitting

1. Run tests: `npm test`
2. Update documentation if needed
3. Commit with conventional commits format

### Commit Message Format

```
<type>(<scope>): <subject>

Types: feat, fix, docs, style, refactor, perf, test, chore
```

Examples:
```bash
feat(cloudfront): add custom error page configuration
fix(s3): correct lifecycle rule expiration
docs(readme): update deployment instructions
```

### Submitting PR

1. Push your branch
2. Create Pull Request on GitHub
3. Fill out the PR template
4. Respond to feedback

## Community

### Getting Help

- **GitHub Issues**: Report bugs
- **GitHub Discussions**: Ask questions

### Recognition

Contributors are recognized in:
- README contributors section
- Release notes

---

## Thank You!

Your contributions make this project better for everyone learning cloud infrastructure.

**Questions?** Open a discussion on GitHub.
**First time contributing?** Look for issues labeled `good first issue`.
