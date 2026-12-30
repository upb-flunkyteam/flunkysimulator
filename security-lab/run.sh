#!/usr/bin/env bash
# Usage: ./run.sh up | test | down
set -euo pipefail
cd "$(dirname "$0")"

up() {
    # Claude Code cloud sessions: pass the proxy's CA to the image builds.
    if [ -f /root/.ccr/ca-bundle.crt ]; then
        cp /root/.ccr/ca-bundle.crt ca/ca.crt
        cp /etc/ssl/certs/java/cacerts ca/cacerts
        export EVENTS_SHIM="${EVENTS_SHIM:-1}"   # jitpack.io is not on the default allowlist
    fi
    docker compose up -d --build
}

run_tests() {
    [ -x .venv/bin/python ] || python3 -m venv .venv
    .venv/bin/pip install -q --disable-pip-version-check -r requirements.txt
    mkdir -p pb
    .venv/bin/python -m grpc_tools.protoc -I../protocol --python_out=pb --grpc_python_out=pb ../protocol/*.proto
    local rc=0 r
    # Exit codes: 0 secure, 1 vulnerable, 2 or more could not run. Report the worst.
    .venv/bin/python tests/probe.py || { r=$?; rc=$r; }
    node tests/xss.js || { r=$?; [ "$r" -gt "$rc" ] && rc=$r; }
    return "$rc"
}

case "${1:-}" in
    up) up ;;
    test) run_tests ;;
    down) docker compose down ;;
    *) echo "usage: $0 up|test|down" >&2; exit 64 ;;
esac
