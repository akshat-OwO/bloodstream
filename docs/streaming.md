# Streaming & Media Pipeline

Bloodstream uses a single OS capture pipeline feeding **two independently negotiated output modes**, tuned for the very different needs of an AI agent CLI versus an interactive human UI.

## Bandwidth Reality

Uncompressed 32-bit BGRA/RGBA frames cannot stream over a tailnet:
- `1280×720 @ 10 fps` = **295 Mbps** raw
- `1920×1080 @ 30 fps` = **1.99 Gbps** raw
- Tailscale provides WireGuard encryption and routing, not guaranteed bandwidth; DERP-relayed paths have substantially higher latency and lower throughput than direct connections.

## Codec Strategy (100% Pure Blood First-Party `pkg/image`)

| Mode | Codec | Why |
|---|---|---|
| **Agent CLI (`screenshot`)** | Lossless **PNG** (full or cropped, optional scale) | Pixel-perfect text & UI boundaries for vision models; zero idle capture overhead |
| **Interactive UI (motion / initial)** | Adaptive **JPEG 4:4:4** (quality 65–85, fallback 4:2:0 under congestion) | Fast encode/decode in `pkg/image`; 4:4:4 preserves crisp colored text |
| **Interactive UI (static / incremental)** | Dirty-region **QOI** or **PNG** tiles (`64×64` / `128×128`) | Low bandwidth when editing code or terminals where only small regions change |
| **Cursor Updates** | Separate cursor position + shape metadata on Control Channel | Smooth local pointer responsiveness without re-encoding desktop frames |
| **Phase 3 (Optional Hardware)** | Negotiated `VideoToolbox` (macOS) / VA-API (Linux) | Future high-motion / video-playback upgrade behind protocol capability flag |

## Dual-Mode Behavior

### 1. Agent Mode (On-Demand)
- Zero continuous capture when no interactive viewer is attached.
- `SnapshotRequest { surface_id, crop, max_width, format: Png }` captures one frame, attaches `FrameMeta`, and streams it over the Media Channel.
- `WaitStableRequest { surface_id, region, stable_for_ms, timeout_ms }` compares frame hashes/diffs locally on the host and returns once pixels settle, avoiding wasteful network polling.

### 2. Interactive Mode (Continuous Adaptive)
- **Bounded Frame Queue (depth 1–2):** If the encoder or socket falls behind, obsolete unsent frames are dropped immediately. Latency never grows unbounded.
- **Adaptive Rate & Quality:** Host tracks send queue fill and RTT/ack pace to step FPS (`30 → 15 → 8`), scale (`1.0 → 0.75 → 0.5`), and JPEG quality dynamically.
- **Explicit Desync Recovery:** Each tile batch carries `base_frame_id` and `frame_id`. If a client misses a delta or resizes, it requests a clean full keyframe (`KeyframeRequest`).

## Engineering Targets & Benchmarks (Phase 2)

Benchmark direct tailnet connections and DERP-relayed connections separately across four workloads (static editor, streaming terminal output, browser scrolling, video playback):

- `1280×720` interactive streaming at **>= 15 fps** on direct tailnet
- Median input-to-visible-response latency **< 150 ms** on LAN
- Flat, bounded RSS memory over a **1-hour** continuous session
- Clean recovery from dropped links, resolution changes, and expired leases
