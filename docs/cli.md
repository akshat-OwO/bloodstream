# CLI & Agent Computer-Use Interface

The `bloodstream` CLI is designed to be equally ergonomic for developers in a terminal and deterministic for AI agents automating remote macOS/Linux machines.

## Design Principles

1. **Structured Output Everywhere:** Every command supports `--json` returning a stable, typed JSON envelope (`{ "ok": true, "data": ... }` or `{ "ok": false, "error": { "code", "message", "retryable" } }`).
2. **Explicit Exit Codes:**
   - `0` — Success
   - `2` — Usage / schema validation error
   - `3` — Transport / Tailscale unreachable
   - `4` — Authentication / pairing / capability denied
   - `5` — Lease conflict (`LEASE_HELD`) or stale geometry (`STALE_GEOMETRY`)
   - `6` — Action timeout or `Indeterminate` outcome
   - `7` — Host OS permission missing or session suspended
3. **Zero Silent Retries on Mutating Actions:** Indeterminate clicks/keystrokes return exit code `6` and `outcome: "Indeterminate"` so agents inspect a fresh screenshot before deciding whether to retry.

## Command Surface (Phase 1 MVP)

```sh
# Local diagnostics & setup
bloodstream doctor [--json]
bloodstream service status [--json]

# Tailnet peer discovery & pairing
bloodstream devices [--json]
bloodstream pair <peer> [--caps screen.view,input.control] [--json]
bloodstream pair approve <request-id> [--caps ...] [--json]
bloodstream peers list|revoke <node-id> [--json]

# Session & observation
bloodstream displays <peer> [--json]
bloodstream screenshot <peer> [--display <id>] [--crop x,y,w,h] [--max-width <px>] --output <path.png> [--json]
bloodstream wait <peer> [--display <id>] [--stable-for 250ms] [--timeout 5s] [--json]

# Exclusive control lease & input actions
bloodstream control acquire <peer> [--ttl 30s] [--json]
bloodstream control renew <peer> --lease <id> [--ttl 30s] [--json]
bloodstream control release <peer> --lease <id> [--json]

bloodstream click <peer> --lease <id> --frame <frame_id> --x <px> --y <px> [--button left|right|middle] [--count 1|2] [--request-id <id>] [--json]
bloodstream move <peer> --lease <id> --frame <frame_id> --x <px> --y <px> [--json]
bloodstream scroll <peer> --lease <id> --frame <frame_id> --x <px> --y <px> --dx <n> --dy <n> [--json]
bloodstream type <peer> --lease <id> --text "<utf8>" [--request-id <id>] [--json]
bloodstream key <peer> --lease <id> --chord "Meta+S" [--request-id <id>] [--json]
```

## Example Agent Workflow

```sh
# 1. Verify peer and acquire exclusive control
LEASE=$(bloodstream control acquire elitebook --ttl 30s --json | jq -r '.data.lease_id')

# 2. Grab crisp lossless screenshot + geometry metadata
META=$(bloodstream screenshot elitebook --output /tmp/screen.png --json)
FRAME=$(echo "$META" | jq -r '.data.frame_id')

# 3. Click exact pixel coordinate from /tmp/screen.png, type, and wait for UI settle
bloodstream click elitebook --lease "$LEASE" --frame "$FRAME" --x 410 --y 280 --json
bloodstream type elitebook --lease "$LEASE" --text "hello from mac" --json
bloodstream wait elitebook --stable-for 250ms --timeout 5s --json

# 4. Always release lease when done
bloodstream control release elitebook --lease "$LEASE" --json
```

## Phase 3 CLI Additions

- `bloodstream windows <peer> --json` — focused and visible window list with bounding boxes
- `bloodstream a11y <peer> --json` — OS accessibility tree snapshot
- `bloodstream exec <peer> -- <cmd...>` — structured command execution (separate `process.exec` capability)
- `bloodstream ui <peer>` — launch native `bloodstream_ui` window directly into the peer session
