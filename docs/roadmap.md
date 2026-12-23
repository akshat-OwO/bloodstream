# Implementation Roadmap & Gates

Bloodstream is built incrementally with hard verification gates before expanding scope.

## Phase 0 — Feasibility Gates (Prove Platform Interop First)

Before committing to the full daemon and UI, prove six targeted experiments in pure Blood (`v0.0.19`):

| Gate | Experiment | Pass Criterion |
|---|---|---|
| **G0.1** | Blood toolchain & workspace | `blood check`, `blood test`, `blood lint` pass on macOS arm64 and Linux (`elitebook`) |
| **G0.2** | Tailscale LocalAPI `WhoIs` | Both macOS and Linux resolve an incoming tailnet socket's peer `NodeID` and reject unpaired peers |
| **G0.3** | macOS capture (`ScreenCaptureKit` / CoreGraphics) | Blood captures live display pixels and releases buffers cleanly across repeated start/stop cycles |
| **G0.4** | macOS input (`CGEventPost`) | Pointer and keyboard events reach a target app with verified Retina coordinate accuracy |
| **G0.5** | Linux X11 capture & input (`XShm` + `XTest`) | Under a normal graphical user on `elitebook`, Blood captures a display PNG and injects pointer/key events |
| **G0.6** | Native UI rendering (`pkg/ui`) | Native window continuously renders updating pixel buffers without unbounded memory growth |

## Phase 1 — Agent-First Vertical Slice (`macOS ↔ Linux X11`)

- Versioned binary protocol (`pkg/protocol`) + bounded parser property tests
- Zero-trust pairing, capability policy, and exclusive control lease state machine (`pkg/security`) model-checked with `pkg/verify`
- `bloodstreamd` user-session host service (macOS & Linux X11): Tailscale `WhoIs` auth, explicit pairing, 1 display, lossless PNG snapshots, geometry-bound pointer/keyboard/text input, safe modifier reset on disconnect/expiry
- `bloodstream` CLI: `doctor`, `devices`, `pair`, `displays`, `screenshot`, `wait`, `control acquire/renew/release`, `click`, `move`, `scroll`, `type`, `key` with `--json` output
- Live end-to-end verification between this Mac and `elitebook` over Tailscale

## Phase 2 — Interactive Native UI (`bloodstream_ui`)

- Isolated `apps/bloodstream_ui` binary using `pkg/ui` + shared `pkg/client`
- Adaptive JPEG streaming + dirty-rect QOI/PNG tiles + separate cursor channel
- Bounded frame queues with stale-frame drop and explicit keyframe recovery
- Interactive mouse/keyboard forwarding, Retina/DPI scaling, visible active-session indicator, 1-click kill-switch
- Benchmark direct vs DERP connections (target: 1280×720 @ 15 fps, < 150 ms LAN latency, 1-hour flat RSS)

## Phase 3 — Compatibility & Developer Workspace Expansion

- Wayland host backend on named compositors (`xdg-desktop-portal` ScreenCast + PipeWire + RemoteDesktop/EIS)
- Multi-display switching & hot-plug `geometry_rev` handling
- Window inspection (`windows.inspect`) and accessibility tree (`accessibility.read`)
- Optional hardware codecs (`VideoToolbox`, VA-API) behind capability negotiation
- Developer workspace primitives (`clipboard`, `files`, `process.exec`, `terminal.open`) under independent capabilities
- Android viewer app (`android-arm64`) followed by scoped Android hosting exploration
