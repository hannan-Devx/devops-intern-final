#!/usr/bin/env bash
# Reports the host environment. POSIX syntax; bash is used because
# dash on Ubuntu 24.04 rejects "set -o pipefail".
set -euo pipefail

section() {
    printf '\n== %s ==\n' "$1"
}

section "User"
printf 'User: %s\nEffective UID: %s\n' "$(id -un)" "$(id -u)"

section "Host"
printf 'Hostname: %s\nKernel: %s\n' "$(uname -n)" "$(uname -r)"

section "Date (ISO-8601, UTC)"
date -u '+%Y-%m-%dT%H:%M:%SZ'

section "Disk usage"
df -h

section "Memory usage"
if command -v free >/dev/null 2>&1; then
    free -h
else
    echo "free is not available on this host"
fi

section "Docker daemon"
if ! command -v docker >/dev/null 2>&1; then
    echo "Docker CLI not installed"
elif docker info >/dev/null 2>&1; then
    echo "running"
else
    echo "not running or not accessible to this user"
fi
