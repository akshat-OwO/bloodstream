# Wire Protocol Specification (v1)

Bloodstream uses a single, versioned binary protocol over Tailscale TCP sockets, split into two authenticated channels so bulk pixel frames never stall latency-sensitive input or cancellation.

## Transport Channels

1. **Control Channel (TCP #1):** Handshake, capability negotiation, pairing, lease management, display/surface enumeration, input actions, action acks, cursor updates, heartbeats, and teardown.
2. **Media Channel (TCP #2, bound via session token):** On-demand PNG snapshots and adaptive interactive frame/tile streams.

Both channels use the same bounded length-prefixed framing:

```text
+------------------+------------------+------------------+------------------+
| Magic (4 bytes)  | Version (u16 LE) | MsgType (u16 LE) | Length (u32 LE)  |
+------------------+------------------+------------------+------------------+
| Flags (u16 LE)   | Reserved (u16)   | Payload (Length bytes, bounded)     |
+------------------+------------------+------------------+------------------+
```

- **Magic:** `"BSTR"` (`0x42 0x53 0x54 0x52`).
- **Hard Bounds:** Control frames max `256 KiB`; media frames max `16 MiB`; image dimensions max `8192 × 8192`. Violations close the connection immediately.
- **Serialization:** Explicit little-endian binary encoding in `pkg/protocol` — never dependent on compiler struct memory layouts.

## Handshake & Capability Negotiation

1. Client sends `Hello { proto_min, proto_max, client_kind (Ui | Cli), requested_caps, requested_modalities }`.
2. Host verifies socket peer via Tailscale `WhoIs` + local pairing policy.
3. Host responds with `Welcome { proto_ver, session_id, media_bind_token, granted_caps, host_surfaces, supported_codecs, supported_modalities }` or `Reject { code, message }`.
4. Surfaces abstract displays, regions, or single apps (`surface_id`, `name`, `logical_bounds`, `pixel_size`, `scale_milli`, `rotation_deg`, `geometry_rev`).

## Coordinate & Geometry Contract

Every captured frame carries a complete geometry header:

```text
FrameMeta {
    session_id: u64,
    surface_id: u32,
    frame_id: u64,
    geometry_rev: u64,
    encoded_width: u32,
    encoded_height: u32,
    crop_x: u32, crop_y: u32, crop_w: u32, crop_h: u32,
    logical_x: i32, logical_y: i32, logical_w: u32, logical_h: u32,
    scale_milli: u32,
    rotation_deg: u16,
    captured_at_ms: u64,
}
```

- Clients address clicks/moves in **frame pixel coordinates** referencing `frame_id` (or explicit `geometry_rev`).
- The host maps `(frame_x, frame_y)` through crop, scale, rotation, and negative multi-monitor offsets into the OS logical coordinate system.
- If `geometry_rev` no longer matches the active surface geometry, the host rejects the action with `STALE_GEOMETRY` instead of clicking the wrong target.

## Control Leases & Action Semantics

- **Exclusive Lease:** `LeaseAcquire { ttl_ms }` grants a renewable token (`lease_id`, `expires_at_ms`) if no other controller holds an active lease (or fails with `LEASE_HELD { holder_kind, holder_peer }`). `LeaseRenew` extends it; `LeaseRelease` frees it immediately.
- **Idempotency:** Every mutating action carries a client-generated `request_id: u64` with a bounded host deduplication window.
- **Typed Action Outcomes:**

| Outcome | Meaning | Safe Client Behavior |
|---|---|---|
| `Accepted` | Authenticated, lease valid, schema valid | Wait for injection result |
| `Injected` | Submitted to OS input API (`CGEventPost` / `XTest`) | Optionally await visual settle |
| `Observed` | Post-action condition (`wait --stable-for`) satisfied | Action complete |
| `Indeterminate` | Connection dropped or timed out mid-flight | **Do not blindly retry**; inspect state first |

## Recovery & Safety Rules

- Dropping the control channel immediately revokes the peer's lease and releases all held keys/buttons on the host.
- Reconnecting creates a fresh session; agents never silently resume buffered input across a reconnect.
- Host sends `SurfaceChanged` whenever resolution, scale, or display topology changes, incrementing `geometry_rev`.
