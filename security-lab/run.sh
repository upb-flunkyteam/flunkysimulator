#!/usr/bin/env bash
# Usage: ./run.sh up | test | down
set -euo pipefail
cd "$(dirname "$0")"

up() {
    local files=(-f docker-compose.yml)
    if [ -f /root/.ccr/ca-bundle.crt ]; then   # Claude Code cloud session
        cp /root/.ccr/ca-bundle.crt ca/ca.crt
        cp /etc/ssl/certs/java/cacerts ca/cacerts
        local proxy="${HTTPS_PROXY#*://}"; proxy="${proxy%/}"
        docker build -q -f cloud.Dockerfile --target node -t flunky-seclab-node ca
        docker build -q -f cloud.Dockerfile --target jdk -t flunky-seclab-jdk \
            --build-arg PROXY_HOST="${proxy%:*}" --build-arg PROXY_PORT="${proxy##*:}" ca
        files+=(-f docker-compose.cloud.yml)
    fi
    # Maven Central rate-limits cold builds from shared IPs; the Gradle cache makes retries incremental.
    local i
    for i in 1 2 3; do
        docker compose "${files[@]}" build && break
        [ "$i" -lt 3 ] || return 1
        sleep 15
    done
    docker compose "${files[@]}" up -d
}

run_tests() {
    [ -x .venv/bin/python ] || python3 -m venv .venv
    .venv/bin/pip install -q --disable-pip-version-check -r requirements.txt
    mkdir -p pb
    .venv/bin/python -m grpc_tools.protoc -I../protocol --python_out=pb --grpc_python_out=pb ../protocol/*.proto
    local rc=0 r
    docker compose restart -t 2 backend   # state is in memory: start every run clean
    for _ in $(seq 30); do docker compose logs --since 30s backend 2>&1 | grep -q 'Server started' && break; sleep 1; done
    # Exit codes: 0 secure, 1 vulnerable, 2 or more could not run. Report the worst.
    node tests/game.js || { r=$?; [ "$r" -gt "$rc" ] && rc=$r; }
    node tests/xss.js || { r=$?; [ "$r" -gt "$rc" ] && rc=$r; }
    .venv/bin/python tests/probe.py || { r=$?; [ "$r" -gt "$rc" ] && rc=$r; }
    return "$rc"
}

case "${1:-}" in
    up) up ;;
    test) run_tests ;;
    down) docker compose down ;;
    *) echo "usage: $0 up|test|down" >&2; exit 64 ;;
esac
