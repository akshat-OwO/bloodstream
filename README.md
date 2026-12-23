<img src="assets/icon.png" width="72" height="72" alt="bloodstream logo">

# bloodstream

A developer-first remote workspace built in **100% Blood** ([blood-lang.org](https://blood-lang.org)) for streaming and controlling macOS & Linux devices over a Tailscale tailnet — via a **signed native GPU app** or an **AI-agent-friendly CLI**.

## Install

Install prebuilt binaries (`bloodstream`, `bloodstreamd`, `bloodstream_ui`, plus `~/Applications/Bloodstream.app` on macOS and `.desktop` launcher on Linux) with one command:

```sh
curl -fsSL https://raw.githubusercontent.com/akshat-OwO/bloodstream/main/install.sh | sh
```

### Quickstart (`macOS ↔ Linux`)

```sh
# 1. Verify Tailscale, OS permissions, and install the user-session host service
bloodstream doctor
bloodstream service install

# 2. Pair the controlling peer (strict default-deny via Tailscale WhoIs)
bloodstream peers pair <peer> --caps screen.view,input.control
# Optional Phase 3 dev capabilities (opt-in per peer):
# bloodstream peers pair <peer> --caps screen.view,input.control,windows.inspect,accessibility.read,clipboard.read,clipboard.write,files.read,files.write,process.exec --files-root ~/workspace

# 3. Interactive GPU streaming UI or CLI / AI-agent computer use
bloodstream_ui --peer <peer>
bloodstream bench <peer> --frames 30 --max-width 1280
bloodstream screenshot <peer> --output /tmp/screen.png --json
bloodstream control acquire <peer> --ttl 30000 --json
bloodstream click <peer> --x 640 --y 360 --json
bloodstream wait <peer> --stable-for 250 --timeout 5000 --json
bloodstream windows <peer> --json
bloodstream clipboard get <peer> --json
bloodstream files ls <peer> --path . --json
bloodstream exec <peer> -- uname -a
```

## Documentation

See [docs/README.md](docs/README.md) for the full architecture, security model, protocol specification, and roadmap (`v0.3.0` brings Android viewer support):

- [Requirements](docs/requirements.md) · [Dependency Charter](docs/dependencies.md) · [Architecture](docs/architecture.md)
- [Security & Threat Model](docs/security.md) · [Platform Matrix](docs/platforms.md) · [Wire Protocol (v1)](docs/protocol.md)
- [Streaming Pipeline](docs/streaming.md) · [CLI & Agent Interface](docs/cli.md) · [Roadmap](docs/roadmap.md)

## License

MIT — see [LICENSE](LICENSE).
