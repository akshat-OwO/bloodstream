# Bloodstream Documentation

Welcome to the `bloodstream` specification and architecture docs.

## Index

| Document | Contents |
|---|---|
| [requirements.md](requirements.md) | Product vision, dual CLI/UI workflows, acceptance criteria, and MVP exclusions |
| [dependencies.md](dependencies.md) | 100% Blood Dependency Charter, pinned toolchain (`v0.0.19`), and OS prerequisites |
| [architecture.md](architecture.md) | Workspace layout, component boundaries, process model, and session lifecycle |
| [security.md](security.md) | Threat model, Tailscale `WhoIs` fail-closed auth, pairing, capabilities, and safety controls |
| [platforms.md](platforms.md) | macOS (`ScreenCaptureKit`/`CGEventPost`), Linux X11 (`XShm`/`XTest`), Wayland, and Android notes |
| [protocol.md](protocol.md) | Dual-channel framed TCP protocol, geometry contract, leases, and action outcomes |
| [streaming.md](streaming.md) | Dual-mode media pipeline (agent PNG vs interactive adaptive JPEG + dirty tiles) |
| [cli.md](cli.md) | Command surface, exit codes, `--json` schemas, and AI-agent computer-use loop |
| [roadmap.md](roadmap.md) | Phase 0 feasibility gates and phased delivery plan (Phases 1–3) |

## Engineering Guardrails

- **Modularity:** Every source file must stay at or below **400 LOC** with clean directory boundaries.
- **Verification:** Use Blood's built-in verification suite (`blood test`, property tests, `pkg/verify` model checking, `blood check`, `blood lint`).
- **VCS Discipline:** Keep commits atomic, clean, and well-scoped per milestone.
