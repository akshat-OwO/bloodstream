# Bloodstream Architecture

## High-Level Topology

Bloodstream runs as a **user-session host service** (`bloodstreamd`) on any device that accepts remote viewing or control, and exposes two thin client frontends (**CLI** and **Native UI**) built on a shared Blood client core.

```text
Controller Device (macOS / Linux)                 Host Device (macOS / Linux)
┌────────────────────┐  ┌──────────────────┐      ┌──────────────────────────────────┐
│ Native UI (pkg/ui) │  │ CLI (bloodstream)│      │ bloodstreamd (GUI user session)  │
└─────────┬──────────┘  └────────┬─────────┘      │  ┌────────────────────────────┐  │
          └──────────┬───────────┘                │  │ Tailnet Listener + WhoIs   │  │
                     ▼                            │  │ Pairing & Capability Gate  │  │
           ┌───────────────────┐   Tailscale      │  └─────────────┬──────────────┘  │
           │ Shared Client Core├───WireGuard──────►                ▼                 │
           │  • Control TCP    │   (100.64/10)    │  ┌────────────────────────────┐  │
           │  • Media TCP      │                  │  │ Session & Lease Arbiter    │  │
           └───────────────────┘                  │  │ (1 Controller, N Viewers)  │  │
                                                  │  └──────┬──────────────┬──────┘  │
                                                  │         ▼              ▼         │
                                                  │  ┌────────────┐ ┌─────────────┐  │
                                                  │  │ Media Pipe │ │ OS Backend  │  │
                                                  │  │ PNG/JPEG/  │ │ macOS SCK / │  │
                                                  │  │ Dirty Tile │ │ Linux X11   │  │
                                                  │  └────────────┘ └─────────────┘  │
                                                  └──────────────────────────────────┘
```

## Workspace & Package Layout

Every source file is kept under **400 LOC** with clear domain boundaries:

```text
bloodstream/
├── docs/                  # Requirements, architecture, security, protocol, roadmap
├── workspace.blood        # Root Blood workspace manifest
├── pkg/
│   ├── protocol/          # Wire framing, messages, version/capability negotiation, geometry
│   ├── security/          # Pairing records, capability policy, session & lease state machine
│   ├── tailscale/         # Tailscale LocalAPI discovery & WhoIs peer identity verification
│   ├── media/             # Capture pipeline adapter, PNG/JPEG/QOI encoders, dirty-rect diffing
│   ├── platform/          # OS-neutral capture/input traits + macOS & Linux X11 backends
│   ├── client/            # Shared client core (control/media channels, reconnect, lease mgmt)
│   └── host/              # bloodstreamd session loop, backpressure, modifier reset, IPC
└── apps/
    ├── bloodstream/       # CLI entry point (doctor, devices, pair, connect, screenshot, input)
    ├── bloodstreamd/      # User-session host daemon entry point
    └── bloodstream_ui/    # Native GPU viewer/controller app (isolated pkg/ui dependency)
```

## Logical Components & Responsibilities

| Component | Responsibility |
|---|---|
| **`pkg/protocol`** | Bounded binary wire framing (`length + type + payload`), message codecs, capability bitsets, surface/geometry contracts, action outcome types. Zero OS or UI imports. |
| **`pkg/security`** | Explicit pairing store, default-deny capability checks, exclusive controller lease state machine, verified with `pkg/verify` model checking. |
| **`pkg/tailscale`** | LocalAPI HTTP-over-Unix-socket (Linux) and authenticated local TCP endpoint (macOS variants) for `/localapi/v0/status` and `/localapi/v0/whois`. |
| **`pkg/platform`** | Trait-like service interfaces (`DisplayCapture`, `InputInjector`, `PermissionProbe`) implemented per OS (`macos` via ScreenCaptureKit + `CGEventPost`, `linux_x11` via `MIT-SHM` + `XTest`). |
| **`pkg/media`** | Dual-mode output from one capture buffer: lossless on-demand PNG for agents; adaptive JPEG + dirty-rect lossless tiles for interactive UI. |
| **`pkg/host`** | Accepts tailnet sockets, verifies peer via `WhoIs`, enforces pairing/leases, bounds queues, tracks held keys for safe reset, exposes local status/kill-switch IPC. |
| **`pkg/client`** | Shared transport and session client used by both CLI and Native UI. |

## Process & Session Lifecycle

1. **User-Session Execution:** `bloodstreamd` runs strictly under the logged-in graphical user (`LaunchAgent` on macOS, `systemd --user` on Linux `graphical-session.target`), never as root.
2. **State Transitions:** Screen lock, user logout, or OS permission revocation transitions the host session to `Suspended`, immediately halting capture/input and releasing any held keys.
3. **Graceful Teardown:** Stopping a session or losing transport connectivity cancels pending input queues, releases held modifiers/buttons, expires the active control lease, and releases native capture buffers cleanly.
