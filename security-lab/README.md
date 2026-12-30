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

- `tests/probe.py`: login, ownership, spoofing, CORS and resource-limit checks
- `tests/game.js`: two players set up and play a round through the real UI (exits 2 if that breaks)
- `tests/xss.js`: stored XSS through the player name, using two browser sessions

Each check prints `SECURE` or `VULNERABLE`. Exit code: 0 = all secure, 1 = something is
vulnerable, 2 or more = a test could not run.

## Images

The lab builds the production Dockerfiles from `docker/`. In a cloud session,
`docker-compose.cloud.yml` swaps in base images that trust the session's proxy
(`cloud.Dockerfile`); the Dockerfiles themselves are the same.
