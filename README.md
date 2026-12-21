# chezburber-security

Shared security testing pipeline for Chezburber Studios repositories.

This repository holds the standard, free, local-first security tooling that every
studio repository calls. It contains no application code.

## What is here

| Path | Purpose |
| --- | --- |
| `docs/security/audit.md` | Audit of all five repositories, tool coverage, reuse decisions, gaps and limits |
| `docs/security/findings-register.json` | Master findings register (source of truth) |
| `docs/security/findings-register.md` | Rendered register (all repositories) |
| `docs/security/risk-assessment-template.md` | Template for a written release-gate exception |
| `tooling/tool-versions.lock` | Exact tool versions, official download sources and checksums (canonical copy) |
| `tooling/gitleaks.base.toml` | Base Gitleaks configuration (default rules + tooling directory allowlist) |
| `.github/workflows/reusable-*.yml` | Reusable GitHub Actions workflows called by each repository |
| `scripts/security/` | Local toolkit: install with checksum checks, run Gitleaks / Semgrep CE / OSV-Scanner / Trivy / ZAP / fuzz, redact reports, release gate, register renderer |

Each studio repository has a copy of `scripts/security/` and
`docs/security/tool-versions.lock`, its own `.github/workflows/security.yml`,
`.github/dependabot.yml`, `.gitleaks.toml`, `.githooks/pre-commit`,
`SECURITY.md`, `docs/security/findings-register.{md,json}` and
`docs/security/assessment-<version>.md`.

## How a repository uses the pipeline

1. **Pull requests / pushes:** `.github/workflows/security.yml` calls the
   reusable workflows in this repository at a pinned commit SHA: Gitleaks,
   Semgrep Community Edition (free rules only), OSV-Scanner, Trivy and an
   OWASP ZAP baseline scan against a loopback test server. Repositories without
   an existing CI also run their test suite and fuzz targets there.
2. **Local machine:**
   ```bash
   bash scripts/security/install-tools.sh      # downloads pinned tools, verifies checksums
   bash scripts/security/install-hooks.sh      # enables the Gitleaks pre-commit hook
   bash scripts/security/run-all.sh            # same checks as CI, reports in security-reports/
   bash scripts/security/verify-tools.sh       # installed versions vs lock file
   node scripts/security/release-gate.mjs      # release gate for the current checkout
   ```
3. **Reports:** redacted reports go to `security-reports/` (git-ignored). Tool
   failures, exclusions and untested areas go into the versioned assessment
   report `docs/security/assessment-<version>.md`.
4. **Fixes:** log each finding in the register with ID, tool, severity,
   location, status, remediation and verification result. Run regression tests
   after each fix and record the result. Get a cross-agent (or second-person)
   review before merge. Never suppress a legitimate finding to pass a check.

## Version pinning and updates

All tool versions and checksums are in `docs/security/tool-versions.lock` in
each repository (identical copy of `tooling/tool-versions.lock` here). The
update procedure is written at the top of that file. In short: change one
version with its official URL and checksum, run
`install-tools.sh --clean`, `verify-tools.sh` and `run-all.sh`, then merge via a
reviewed pull request (Dependabot handles the `github-actions` ecosystem).
Nothing downloads "latest"; a missing or mismatched checksum stops the install.

## Safety rules

- Dynamic scans (ZAP) and fuzzing run only against isolated test environments
  with synthetic data. Never point ZAP or fuzzers at production. The target
  guard (`scripts/security/zap-guard.mjs`) refuses non-loopback hosts except
  the isolated test environment marked with `ZAP_ISOLATED_TEST_ENV=1`, and
  always refuses the production host list in the lock file.
- OWASP ZAP baseline runs in CI; active scanning uses the separate
  `reusable-zap-active.yml` workflow (GitHub Environment `isolated-test`,
  manual dispatch only) and `run-zap-active.sh` (requires
  `--i-understand-active-scan`).
- Reports and logs are redacted by `scripts/security/redact.mjs`. Never paste
  credentials, tokens, personal data or household data into a report or issue.

## Release gate

`scripts/security/release-gate.mjs` blocks a release when a verified,
unresolved critical or high-severity finding exists. An exception is accepted
only when a written risk assessment is **approved** and stored in the
repository at `docs/security/risk-assessments/<FINDING-ID>.md` with
`Status: approved`, `Approved-by`, `Approved-on` and a future `Expires` date.
A tagged release also requires `docs/security/assessment-<version>.md`.

## Certification statement

Automated scans and these reports are **not** an independent third-party
security certification. They reduce risk and give a repeatable record; they do
not prove that any application is secure.

## Syncing the shared toolkit to checkouts

When this repository changes, run from here:

```bash
bash scripts/security/sync-to-repos.sh
```

It copies `scripts/security/`, `docs/security/tool-versions.lock` and
`docs/security/risk-assessment-template.md` into each repository checkout
under `repos/`, and adds `.security-tools/` and `security-reports/` to their
`.gitignore`. Repository-specific files (workflows, SECURITY.md, registers,
reports, fuzz targets) are maintained per repository.

## First push checklist

1. Create `MadZombie83/chezburber-security` and push this repository at the
   commit SHA referenced by the caller workflows (`__SHARED_SHA__` placeholders
   were replaced with the local commit SHA).
2. Push the five repositories (or open pull requests).
3. Run each `Security` workflow once, fix any start-command issues (notably
   Carribrary's ZAP start command), and mark Gitleaks, Semgrep, OSV-Scanner,
   Trivy, ZAP baseline and the test suite as required checks.
