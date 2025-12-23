# Architecture Diagrams

This directory contains Mermaid diagram files for visualizing the infrastructure architecture.

## Files

- `architecture.mmd` - High-level system architecture
- `data-flow.mmd` - Content publishing and delivery flow

## Viewing Diagrams

### GitHub

Mermaid diagrams render automatically in GitHub markdown files.

### VS Code

Install the "Markdown Preview Mermaid Support" extension.

### Online

Use [Mermaid Live Editor](https://mermaid.live) to view and edit diagrams.

### CLI

```bash
npm install -g @mermaid-js/mermaid-cli
mmdc -i architecture.mmd -o architecture.png
mmdc -i data-flow.mmd -o data-flow.png
```

## Diagram Previews

### Architecture Overview

```mermaid
graph TB
    Users --> CloudFront --> S3
    S3 --> KMS
    CloudFront --> CloudWatch
```

### Data Flow

```mermaid
sequenceDiagram
    Editor->>S3: Upload content
    Reader->>CloudFront: Request content
    CloudFront->>S3: Fetch from origin
    S3-->>Reader: Deliver content
```
