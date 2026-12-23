# Platform Matrix & OS Backends

Bloodstream isolates all OS-specific APIs behind `pkg/platform` service boundaries so protocol, security, and client logic remain completely platform-agnostic.

## Support Matrix

| Platform | Role in MVP | Capture Backend | Input Backend | Session Service |
|---|---|---|---|---|
| **macOS 15+ (arm64)** | Host + CLI + Native UI | `ScreenCaptureKit` (fallback probe only for diagnostics) | `CoreGraphics` (`CGEventPost`) | `LaunchAgent` (GUI user session) |
| **Linux X11 (x64/arm64)** | Host + CLI + Native UI | `MIT-SHM` (`XShmGetImage`) + `XGetImage` fallback | `XTest` (`XTestFake*Event`) | `systemd --user` (`graphical-session.target`) |
| **Linux Wayland** | Phase 3 Host | `xdg-desktop-portal` ScreenCast + PipeWire | RemoteDesktop portal + EIS | `systemd --user` (`graphical-session.target`) |
| **Headless Linux** | Phase 3 Host | Virtual X11 (`Xvfb`) + `XShm` | `XTest` | Dedicated virtual session |
| **Android (arm64)** | Phase 3 Viewer (Host later) | Future: `MediaProjection` | Future: `AccessibilityService` (policy-constrained) | Foreground service |

## macOS Backend Details

- **Capture (`ScreenCaptureKit`):** Apple deprecated `CGDisplayStream` and `CGWindowListCreateImage` on macOS 15; using them triggers recurring OS consent prompts. Bloodstream targets `ScreenCaptureKit` via `pkg/objc` / C ABI shims where needed, carefully managing buffer retain/release, dispatch-queue thread affinity, and teardown synchronization.
- **Input (`CGEventPost`):** Posts pointer moves/clicks, scroll deltas, keycodes, and Unicode text events into the active user session. Note that `CGEventPost` returns `void` and cannot confirm application handling.
- **TCC Permissions:**
  - **Screen Recording** (`CGPreflightScreenCaptureAccess` / `CGRequestScreenCaptureAccess`)
  - **Accessibility** (`AXIsProcessTrustedWithOptions`)
  - Checked independently by `bloodstream doctor`. Changes may require restarting `bloodstreamd`.
- **Retina / HiDPI Geometry:** A captured buffer (e.g., `3024×1964`) maps to a smaller logical point space (e.g., `1512×982`) and may include non-zero or negative multi-monitor origins. Bloodstream records exact `logical_bounds`, `capture_rect`, `encoded_px`, `scale_factor`, and `rotation` on every frame instead of assuming `2x`.
- **Session States:** Capture and input automatically suspend on screen lock, fast user switch, logout, or permission revocation.

## Linux X11 Backend Details (MVP)

- **Capture (`MIT-SHM` + `Xrandr`):** Uses `XShmCreateImage` / `XShmGetImage` into a shared-memory segment for fast frame grabs, falling back to `XGetImage` if `MIT-SHM` is unavailable. `Xrandr` supplies display IDs, bounds, scale, and rotation.
- **Input (`XTest`):** Uses `XTestFakeMotionEvent`, `XTestFakeButtonEvent`, and `XTestFakeKeyEvent` via `libXtst`. Queries keyboard mapping cleanly and tracks pressed keycodes/buttons for guaranteed release on teardown.
- **Environment:** Runs inside the logged-in graphical user session with valid `DISPLAY` and `XAUTHORITY`. Missing or multiple graphical sessions are surfaced explicitly by `bloodstream doctor`.

## Linux Wayland (Phase 3)

Wayland intentionally forbids ambient desktop capture and input injection. Each desktop environment (GNOME/Mutter, KDE/KWin, wlroots) differs in portal support:

1. Open an `org.freedesktop.portal.RemoteDesktop` + `ScreenCast` session.
2. Select screen sources and input devices via interactive user consent.
3. Persist single-use restore tokens safely (handling restore failures gracefully).
4. Stream frames over PipeWire and inject input over EIS (`libei`) where supported.
5. Never require `/dev/uinput` as a default prerequisite.

## Android Future-Proofing

Protocol v1 models **surfaces, capabilities, and input modalities** rather than assuming every host is a desktop with keyboard + mouse:
- Surfaces may represent a full display or a single captured application window (Android 14+ `MediaProjection`).
- Input modalities negotiate optional `pointer`, `keyboard`, `touch` (multi-contact gestures), and `text`.
- Android viewer ships before Android host due to per-session `MediaProjection` prompts and Google Play restrictions on autonomous `AccessibilityService` control.
