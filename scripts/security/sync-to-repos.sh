#!/usr/bin/env bash
# Copy the canonical toolkit and lock file from chezburber-security into every
# studio repository checkout under ./repos/.
# Usage: bash scripts/security/sync-to-repos.sh
# Only shared files are synced. Repository-specific files (workflows,
# SECURITY.md, reports, registers, fuzz targets) are maintained per repo.
set -euo pipefail
SHARED_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
REPOS_DIR="${REPOS_DIR:-$SHARED_ROOT/repos}"

[ -d "$REPOS_DIR" ] || { echo "No repos directory at $REPOS_DIR" >&2; exit 2; }
for repo in "$REPOS_DIR"/*; do
  [ -d "$repo/.git" ] || continue
  name="$(basename "$repo")"
  mkdir -p "$repo/scripts/security/lib" "$repo/docs/security"
  # Copy scripts except sync-to-repos.sh (only the shared repo needs it).
  for f in "$SHARED_ROOT/scripts/security"/*; do
    [ -f "$f" ] || continue
    [ "$(basename "$f")" = "sync-to-repos.sh" ] && continue
    install -m 0755 "$f" "$repo/scripts/security/$(basename "$f")"
  done
  for f in "$SHARED_ROOT/scripts/security/lib"/*; do
    [ -f "$f" ] || continue
    install -m 0644 "$f" "$repo/scripts/security/lib/$(basename "$f")"
  done
  install -m 0644 "$SHARED_ROOT/tooling/tool-versions.lock" "$repo/docs/security/tool-versions.lock"
  install -m 0644 "$SHARED_ROOT/docs/security/risk-assessment-template.md" "$repo/docs/security/risk-assessment-template.md"
  install -m 0644 "$SHARED_ROOT/docs/security/audit.md" "$repo/docs/security/audit.md"
  # Local tool and report directories are never committed.
  touch "$repo/.gitignore"
  for entry in '.security-tools/' 'security-reports/'; do
    grep -qxF "$entry" "$repo/.gitignore" || printf '%s\n' "$entry" >> "$repo/.gitignore"
  done
  echo "synced toolkit + lock + template + audit + gitignore -> $name"
done
