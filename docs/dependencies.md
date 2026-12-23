# Dependency Charter

## Charter Statement

> All Bloodstream-authored application code is written in **Blood** (`blood-lang.org`). Bloodstream permits the pinned Blood toolchain and its first-party `.Blood` packages, native operating-system frameworks and system libraries accessed via Blood's `extern service` FFI, and an independently installed Tailscale client (`tailscaled` / Tailscale app). No third-party language runtimes (Node, Python, Go, Rust), Electron/browser shells, or external media binaries (FFmpeg) are permitted.

## Pinned Toolchain

- **Compiler:** Blood `v0.0.20` (pre-alpha; pinned per workspace; no backward compatibility assumed before 1.0).
- **Build Prerequisites:**
  - **macOS (arm64, macOS 15+):** Xcode Command Line Tools 16.3+.
  - **Linux (x86-64-v3 / arm64):** glibc 2.27+, Clang 16+ (Clang 19+ for `pkg/ui`). Set `BLOOD_CPU=generic` for older CPUs if needed.

## Permitted First-Party Blood Packages (`source: .Blood`)

| Package | Used By | Purpose | Notes |
|---|---|---|---|
| `std` | All packages | Core types, collections, JSON, bytes, tasks, compression, OS/FFI | Zero external deps |
| `pkg/verify` | Protocol & session tests | Bounded state-machine model checking | Dev/test only |
| `pkg/image` | Host & clients | PNG, JPEG (4:4:4 / 4:2:0), QOI encoding/decoding, resize, diff | Pure Blood |
| `pkg/objc` | macOS platform backend | Objective-C runtime, CoreGraphics, dispatch blocks | Links macOS ObjC runtime |
| `pkg/ui` | Native UI client only | Native GPU desktop windowing, controls, canvas/image blitting | Isolated from daemon & CLI; see Linux notes below |

### Explicitly Avoided First-Party Packages

- **`pkg/quic`:** Avoided for MVP because it pulls in `ngtcp2` and OpenSSL 3.5+. Bloodstream uses framed TCP over Tailscale instead.
- **`pkg/tls` / `std.crypto`:** Explicitly marked unaudited in Blood `v0.0.19`. Not relied upon for primary transport confidentiality or authentication; Tailscale's WireGuard tunnel and LocalAPI `WhoIs` provide transport security and peer identity.
- **`pkg/ffv1`:** Unsuitable as a desktop codec (YUV 4:2:0 keyframes-only with dimension restrictions).

## Operating-System & Runtime Prerequisites

| Component | macOS | Linux (MVP X11) |
|---|---|---|
| **Tailnet** | Tailscale app or `tailscaled` | `tailscaled` daemon |
| **Host Capture** | `ScreenCaptureKit`, `CoreGraphics`, `CoreMedia`, `CoreVideo` | `libX11`, `libXext` (MIT-SHM), `libXrandr` |
| **Host Input** | `CoreGraphics` (`CGEventPost`), `ApplicationServices` (AX check) | `libXtst` (XTest) |
| **Native UI (`pkg/ui`)** | Metal, AppKit, CoreText (system frameworks) | Vulkan driver, `wgpu-native` v29, Wayland/XCB, `xkbcommon`, FreeType, HarfBuzz, Fontconfig |

## Isolation Rule

UI dependencies (`pkg/ui` and `wgpu-native` on Linux) **must never** be imported by the protocol library, the host service (`bloodstreamd`), or the CLI (`bloodstream`). Headless servers, SSH boxes, and CLI-only machines build and run `bloodstream` and `bloodstreamd` without any GPU or UI libraries installed.
