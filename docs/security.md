# Security & Threat Model

Remote desktop control grants effective access to everything the logged-in user can reach. A peer allowed to inject keyboard input can open a terminal even if dedicated command execution is disabled. Bloodstream therefore treats `input.control` as a **highly privileged capability** and enforces defense-in-depth at every boundary.

## Threat Assumptions

1. **A Tailnet Is Not Flat-Trust:** A user's tailnet may include shared nodes, tagged servers, mobile devices, or a compromised personal device. Tailnet IP reachability (`100.64.0.0/10`) alone is **never** sufficient authorization.
2. **Transport Confidentiality:** For the Blood `v0.0.19` prototype, transport confidentiality and anti-spoofing rely on Tailscale's audited WireGuard tunnel rather than Blood's unaudited `pkg/tls` / `std.crypto`.
3. **Host Boundary:** `bloodstreamd` runs unprivileged as the logged-in user. No elevated root helper runs on the network boundary.
4. **Pre-Alpha Language Hardening:** Because Blood `v0.0.19` has documented ownership-checker gaps, every wire parser and media decoder must strictly bound message lengths, image dimensions, decompressed sizes, and allocations, and be covered by property/fuzz tests.

## Fail-Closed Identity Verification

Every incoming connection follows this strict sequence before entering the session protocol:

1. **Tailnet-Only Bind:** Listener binds exclusively to the local device's Tailscale IPv4/IPv6 address (never `0.0.0.0` or LAN interfaces).
2. **Kernel Peer Extraction:** Extract the true remote `(ip, port)` directly from the accepted OS socket (`getpeername`), never from client-supplied headers or payloads.
3. **LocalAPI `WhoIs`:** Query the trusted local Tailscale daemon (`WhoIs(remote_addr)`) to resolve canonical `NodeID`, `NodeKey`, `UserProfile`, `Tags`, and any Tailscale Grant app capabilities.
4. **Fail-Closed Check:** If LocalAPI is unreachable, returns an error, or cannot map the socket peer to a valid tailnet node, immediately close the socket.
5. **Local Pairing & Policy Check:** Match `NodeID` (and user/tag policy) against the host's local pairing registry (`~/.config/bloodstream/peers.json`, `0600` permissions). Reject unknown peers unless an explicit interactive pairing window is open.
6. **Scoped Session Issuance:** Grant only the explicitly approved capability set with a bounded session lifetime; revalidate when policy or connectivity changes.

### Tailscale LocalAPI Platform Notes

- **Linux:** Typically `/run/tailscale/tailscaled.sock` (Unix domain socket, HTTP/1.1).
- **macOS:** Depending on standalone vs App Store / system-extension variant, LocalAPI may listen on a local authenticated TCP port with a per-user credential file or a Unix socket. `pkg/tailscale` detects and supports both without shelling out blindly.

## Capability Model (Default-Deny)

Capabilities are granted independently per paired peer and persisted on the host:

| Capability | Meaning | MVP Status |
|---|---|---|
| `screen.view` | Capture display frames and cursor metadata | Phase 1 |
| `input.control` | Acquire exclusive lease to inject pointer, keyboard, text | Phase 1 |
| `windows.inspect` | List visible windows and focused window geometry | Phase 3 |
| `accessibility.read` | Inspect OS accessibility tree | Phase 3 |
| `clipboard.read` / `clipboard.write` | Read or write host clipboard | Phase 3 |
| `files.read` / `files.write` | Transfer files within allowed paths | Phase 3 |
| `process.exec` / `terminal.open` | Run structured commands or open PTY | Phase 3 (deferred until desktop auth proven) |

## Active-Session Safety Controls

- **Exclusive Control Lease:** Multiple `screen.view` peers may watch simultaneously; at most **one** peer may hold `input.control` at any instant via a short-TTL renewable lease (default `30s`).
- **Visible Host Indicator:** While any peer is connected, the host records active session state and exposes a local indicator + instant kill-switch (`bloodstreamd revoke --all` / local hotkey / UI banner).
- **Safe Input Reset:** On disconnect, lease expiry, revocation, or screen lock, the host releases every currently pressed key, modifier, and mouse button, and cancels queued actions.
- **Zero Sensitive Logging:** Never log screenshots, clipboard text, typed keystrokes, or command payloads.
- **Local IPC Permissions:** Host control Unix socket is restricted to the owning OS user (`0700` directory / `0600` socket).
