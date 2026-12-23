# Bloodstream Requirements

Bloodstream is a developer-first, cross-platform remote workspace that streams and controls devices connected over a Tailscale tailnet. It exposes a shared session protocol consumed by both a **native GPU UI app** (for human interactive work) and a **structured CLI** (for scripting and AI-agent computer use).

## Core Goals

1. **Tailnet-Native Remote Workspace:** Discover and connect to devices on a Tailscale tailnet without port forwarding, cloud relays of our own, or custom VPN setup.
2. **Dual Interaction Mediums:**
   - **CLI (Agent-First):** Machine-readable `--json` outputs, on-demand lossless screenshots with explicit geometry metadata, geometry-bound input actions, visual stability waits, and deterministic error/outcome codes.
   - **Native UI (Interactive):** Low-latency adaptive frame streaming, separate cursor updates, responsive keyboard/pointer control, and clean reconnect/recovery.
3. **Bidirectional MVP (`macOS ↔ Linux`):** First-class support for macOS (Apple Silicon, macOS 15+) and Linux (X11 first, Wayland next) acting as both host and controller.
4. **Honest, Guided Setup:** One-time guided setup (`bloodstream doctor` + OS permission onboarding + explicit peer pairing), followed by frictionless reconnection within active graphical user sessions.
5. **100% Bloodstream Code in Blood:** Written in Blood (`blood-lang.org`) with modular files (`<= 400 LOC` per file), verified with `blood test`, property tests, and `pkg/verify` state-machine models.

## Target Platforms & Scope

| Phase | Platforms | Capabilities |
|---|---|---|
| **Phase 0** | macOS arm64, Linux X11 | Feasibility gates for capture, input, UI blitting, Tailscale `WhoIs`, and packaging |
| **Phase 1 (MVP Core)** | macOS ↔ Linux X11 | Active unlocked user session, 1 display, explicit pairing, lossless PNG screenshots, pointer/keyboard/text input, exclusive control leases, structured CLI |
| **Phase 2 (MVP UI)** | macOS ↔ Linux X11 | Interactive native UI client (`pkg/ui`), adaptive JPEG + dirty-rect tiles, cursor stream, bounded queues, reconnect & modifier release |
| **Phase 3 (Expansion)** | Wayland, multi-display, Android viewer | Named Wayland portals (PipeWire + RemoteDesktop/EIS), multi-monitor, accessibility/window inspection, optional hardware codecs, dev primitives (`exec`/`pty`/files), Android viewer |

## Measurable Acceptance Criteria

- **Setup & Diagnostics:** `bloodstream doctor --json` accurately detects Tailscale connectivity, display backend, and missing OS permissions on macOS and Linux.
- **Security:** Unpaired tailnet peers and non-tailnet connections are rejected fail-closed before any capture or input backend is invoked.
- **Coordinate Accuracy:** Clicking a screenshot pixel on a Retina macOS display or Linux X11 display lands on the exact target UI element; stale geometry revisions are rejected before injection.
- **Interactive Streaming (Phase 2):** 1280×720 at >= 15 fps on a direct tailnet connection; median input-to-visible-response < 150 ms on LAN; bounded memory over a 1-hour session; zero stuck modifier keys across disconnect/expiry.
- **Code Quality:** Every source file `<= 400 LOC`; `blood check`, `blood lint`, `blood test`, and `pkg/verify` models pass cleanly.

## Explicit MVP Exclusions

- Unattended pre-login / lock-screen / root-daemon desktop capture
- Direct Linux DRM/KMS capture or `/dev/uinput` by default
- Custom application-layer cryptography or unaudited TLS as the primary security boundary
- Arbitrary remote shell execution (`process.exec`) and file sync before desktop authorization is proven
- Android hosting (Android viewer precedes Android host)
