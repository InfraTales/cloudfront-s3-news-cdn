# Basic Setup Example

This example demonstrates how to deploy and use the CloudFront S3 News CDN infrastructure.

## Prerequisites

- Node.js 18+
- AWS CLI configured
- AWS CDK bootstrapped in target account/region

## Quick Start

```bash
# From repository root
npm install
npm run deploy
```

## Uploading Content

After deployment, upload content to the S3 bucket:

```bash
# Get bucket name from outputs
BUCKET=$(cat cdk-outputs.json | jq -r '.TapStackdev.WebsiteBucketNamedev')

# Create index.html
cat > index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>News Website</title>
</head>
<body>
    <h1>Welcome to News Website</h1>
    <p>This content is delivered via CloudFront CDN.</p>
</body>
</html>
EOF

# Upload with KMS encryption
aws s3 cp index.html s3://$BUCKET/index.html \
  --content-type "text/html" \
  --sse aws:kms \
  --sse-kms-key-id alias/news-website-dev

# Create 404 page
cat > 404.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Page Not Found</title>
</head>
<body>
    <h1>404 - Page Not Found</h1>
    <p>The requested page could not be found.</p>
    <a href="/">Return to home</a>
</body>
</html>
EOF

aws s3 cp 404.html s3://$BUCKET/404.html \
  --content-type "text/html" \
  --sse aws:kms \
  --sse-kms-key-id alias/news-website-dev
```

## Accessing Content

```bash
# Get CloudFront domain
DOMAIN=$(cat cdk-outputs.json | jq -r '.TapStackdev.DistributionDomainNamedev')

# Access via browser or curl
curl https://$DOMAIN/
curl https://$DOMAIN/index.html
```

## Publishing Articles

```bash
# Upload article
cat > breaking-news.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Breaking News - Major Event</title>
    <meta charset="utf-8">
</head>
<body>
    <article>
        <h1>Breaking News: Major Event Happening</h1>
        <time datetime="2024-12-01">December 1, 2024</time>
        <p>This is the latest breaking news story...</p>
    </article>
</body>
</html>
EOF

aws s3 cp breaking-news.html s3://$BUCKET/articles/breaking-news.html \
  --content-type "text/html" \
  --cache-control "public, max-age=3600" \
  --sse aws:kms \
  --sse-kms-key-id alias/news-website-dev
```

## Cache Invalidation

When content is updated, invalidate the cache:

```bash
DIST_ID=$(cat cdk-outputs.json | jq -r '.TapStackdev.DistributionIddev')

# Invalidate single file
aws cloudfront create-invalidation \
  --distribution-id $DIST_ID \
  --paths "/articles/breaking-news.html"

# Invalidate all articles
aws cloudfront create-invalidation \
  --distribution-id $DIST_ID \
  --paths "/articles/*"
```

## Cleanup

```bash
# Remove test files
rm -f index.html 404.html breaking-news.html

# Destroy infrastructure (optional)
npm run destroy
```
