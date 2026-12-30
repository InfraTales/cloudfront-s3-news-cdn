# Local test report (2026-12-29, Batch B supporting polish)

Local only: no AWS deploy, no AWS credentials, no paid resources.

- `npm install` in the local sandbox failed on a registry-mirror gap
  (`@aws-sdk/xml-builder@^3.972.47` / `@aws-sdk/core` ranges for the integration-test
  SDK clients had no matching version locally). That is a local registry limitation,
  not a repo finding; the new CI workflow installs on GitHub's registry.
- Unit tests were run against a borrowed local `node_modules` (older CDK lib):
  `npm test` — **20/20 passed (1 suite)**.
- `cdk synth` with dummy account `123456789012` — pass (same borrowed modules).
- CDK dependencies are now pinned to 2.170.0 in `package.json` for reproducibility.
- Not run: integration tests (need a live account), any deploy.
