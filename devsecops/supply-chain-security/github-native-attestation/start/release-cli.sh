#!/usr/bin/env sh
# release-cli: a tiny internal tool distributed as a plain release
# artifact (a tarball on the GitHub Releases page), not a container
# image. This is the "before" state: it works, and it's built and
# published with NO way for a downstream consumer to verify it actually
# came from this repository's real build process, rather than a
# malicious lookalike release asset. See QUESTION.md.
set -eu
echo "release-cli: processing order events from ${1:-./events}"
