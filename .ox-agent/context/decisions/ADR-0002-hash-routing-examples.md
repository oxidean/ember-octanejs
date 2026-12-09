# ADR-0002: Example apps use hash-location routers

Status: accepted (WI-0001)
Date: 2026-12-09

## Context

Example apps live under `examples/<name>/index.html` on the shared vite dev
server. Vite's SPA fallback only rewrites unknown paths to the ROOT
`/index.html` — a history-location route like `/examples/dashboard/feed`
falls back to the wrong app and 404s.

## Decision

Example-app routers use `location: 'hash'` (URLs like
`/examples/dashboard/#/feed`). Deep links work without server config; the
demo-app keeps `history` at rootURL `/` where fallback is correct.

## Consequences

+ Zero vite config; example routes are robust across dev/build/serve.
- Hash URLs are less pretty; irrelevant for test/bench apps.
- If examples later move to real deploys with proper fallback, flip to
  `history` + matching rootURL.
