<img src="assets/icon.png" width="72" height="72" alt="bloodstream logo">

# bloodstream

A developer-first remote workspace built in **100% Blood** ([blood-lang.org](https://blood-lang.org)) for streaming and controlling macOS & Linux devices over a Tailscale tailnet — via a **native GPU app** or an **AI-agent-friendly CLI**.

## Install

Install prebuilt binaries (`bloodstream`, `bloodstreamd`, and `bloodstream_ui` on macOS) with one command:

```sh
curl -fsSL https://raw.githubusercontent.com/akshat-OwO/bloodstream/main/install.sh | sh
```

### Quickstart (`macOS ↔ Linux`)

```sh
# 1. Verify Tailscale and OS permissions on both devices
bloodstream doctor

# 2. Start the user-session host service on the device you want to control
bloodstreamd

# 3. Explicitly pair the controlling peer (default-deny via Tailscale WhoIs)
bloodstream peers pair <peer-name> --caps screen.view,input.control

# 4. Control via CLI (great for AI agents) or Native UI
bloodstream devices
bloodstream displays <peer-name> --json
bloodstream screenshot <peer-name> --output /tmp/screen.png --json
bloodstream click <peer-name> --x 640 --y 360 --json
bloodstream_ui --peer <peer-name>
```

## Documentation

See [docs/README.md](docs/README.md) for the full architecture, security model, protocol specification, and roadmap:

- [Requirements](docs/requirements.md)
- [Dependency Charter](docs/dependencies.md)
- [Architecture](docs/architecture.md)
- [Security & Threat Model](docs/security.md)
- [Platform Matrix](docs/platforms.md)
- [Wire Protocol (v1)](docs/protocol.md)
- [Streaming Pipeline](docs/streaming.md)
- [CLI & Agent Interface](docs/cli.md)
- [Roadmap & Feasibility Gates](docs/roadmap.md)

## License

MIT — see [LICENSE](LICENSE).
