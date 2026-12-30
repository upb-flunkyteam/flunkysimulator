# Security lab

Runs the whole app locally (backend, grpc-web proxy, frontend) and probes it live.
All ports are published on `127.0.0.1` only, and the tests only target localhost.

```bash
./run.sh up     # build and start
./run.sh test   # run the probes
./run.sh down   # stop
```

Needs Docker with Compose, Python 3, and Node.js with `playwright` and its Chromium.
In a Claude Code cloud session, start the Docker daemon (`dockerd`) first and allow
`dl-cdn.alpinelinux.org` in the environment's network settings.

## Tests

- `tests/probe.py`: login, ownership and spoofing checks over gRPC
- `tests/xss.js`: stored XSS through the player name, using two browser sessions

Each check prints `SECURE` or `VULNERABLE`. Exit code: 0 = all secure, 1 = something is
vulnerable, 2 or more = a test could not run.

## Differences from the production images

- The backend uses `eclipse-temurin:11`, because the `openjdk:11` images are gone, and runs as `nobody`.
- The frontend skips npm install scripts and runs as `node`.
- With `EVENTS_SHIM=1` (default in cloud sessions, where JitPack is blocked), `kotlin-events`
  is replaced by `EventShim.kt`. Set `EVENTS_SHIM=0` to build with the real library.
