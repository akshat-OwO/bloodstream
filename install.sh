#!/bin/sh
# Installs bloodstream (bloodstream CLI, bloodstreamd host service, and bloodstream_ui on macOS)
# from a GitHub Release.
#
#   curl -fsSL https://raw.githubusercontent.com/akshat-OwO/bloodstream/main/install.sh | sh
#
# Environment:
#   BLOODSTREAM_VERSION       release to install, for example 0.1.0 (default: the latest release)
#   BLOODSTREAM_INSTALL_DIR   directory for binaries (default: ~/.local/bin)
#   BLOODSTREAM_DOWNLOAD_URL  base URL holding the release assets (default: the GitHub Release)
#
# Supported: macOS (arm64) and Linux (x86_64, arm64).

set -eu

REPO="akshat-OwO/bloodstream"

say() { printf 'bloodstream: %s\n' "$*"; }
die() {
  printf 'bloodstream: error: %s\n' "$*" >&2
  exit 1
}

detect_target() {
  os="$(uname -s)"
  arch="$(uname -m)"
  case "$arch" in
    arm64 | aarch64) arch=aarch64 ;;
    x86_64 | amd64) arch=x86_64 ;;
    *) die "unsupported CPU architecture: $arch" ;;
  esac
  case "$os" in
    Darwin)
      if [ "$arch" = x86_64 ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = 1 ]; then
        arch=aarch64
      fi
      [ "$arch" = aarch64 ] || die "macOS x86_64 is not supported yet (Apple Silicon arm64 required)"
      echo "${arch}-apple-darwin"
      ;;
    Linux)
      echo "${arch}-unknown-linux-gnu"
      ;;
    *) die "unsupported operating system: $os (macOS and Linux only)" ;;
  esac
}

download() {
  if command -v curl >/dev/null 2>&1; then
    curl --proto '=https,file' --proto-redir '=https' --tlsv1.2 -fsSL "$1" -o "$2"
  elif command -v wget >/dev/null 2>&1; then
    wget -q -O "$2" "$1"
  else
    die "curl or wget is required"
  fi
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d ' ' -f 1
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | cut -d ' ' -f 1
  else
    die "sha256sum or shasum is required to verify the download"
  fi
}

install_bin() {
  src="$1"
  dst_dir="$2"
  name="$3"
  cp "$src" "${dst_dir}/.${name}.tmp.$$"
  chmod 0755 "${dst_dir}/.${name}.tmp.$$"
  mv -f "${dst_dir}/.${name}.tmp.$$" "${dst_dir}/${name}"
}

main() {
  target="$(detect_target)"
  version="${BLOODSTREAM_VERSION:-}"
  version="${version#v}"
  if [ -n "${BLOODSTREAM_DOWNLOAD_URL:-}" ]; then
    base="${BLOODSTREAM_DOWNLOAD_URL%/}"
  elif [ -n "$version" ]; then
    base="https://github.com/${REPO}/releases/download/v${version}"
  else
    base="https://github.com/${REPO}/releases/latest/download"
  fi
  install_dir="${BLOODSTREAM_INSTALL_DIR:-${HOME:?HOME is not set}/.local/bin}"
  archive="bloodstream-${target}.tar.gz"

  tmp="$(mktemp -d "${TMPDIR:-/tmp}/bloodstream-install.XXXXXX")"
  trap 'rm -rf "$tmp"' EXIT
  trap 'exit 1' INT TERM

  say "downloading ${base}/${archive}"
  download "${base}/${archive}" "${tmp}/${archive}"
  download "${base}/${archive}.sha256" "${tmp}/${archive}.sha256"

  expected="$(cut -d ' ' -f 1 <"${tmp}/${archive}.sha256")"
  actual="$(sha256_of "${tmp}/${archive}")"
  [ -n "$expected" ] && [ "$expected" = "$actual" ] ||
    die "checksum mismatch for ${archive} (expected ${expected}, got ${actual})"

  tar -xzf "${tmp}/${archive}" -C "$tmp"
  mkdir -p "$install_dir"

  [ -f "${tmp}/bloodstream" ] || die "archive missing bloodstream binary"
  [ -f "${tmp}/bloodstreamd" ] || die "archive missing bloodstreamd binary"

  install_bin "${tmp}/bloodstream" "$install_dir" "bloodstream"
  install_bin "${tmp}/bloodstreamd" "$install_dir" "bloodstreamd"

  extras=""
  if [ -f "${tmp}/bloodstream_ui" ]; then
    install_bin "${tmp}/bloodstream_ui" "$install_dir" "bloodstream_ui"
    extras=", bloodstream_ui"
  fi

  installed="$("${install_dir}/bloodstream" --version)" || die "installed binary failed to execute"
  say "installed ${installed} (bloodstream, bloodstreamd${extras}) to ${install_dir}"

  case ":${PATH:-}:" in
    *":${install_dir}:"*) ;;
    *) say "${install_dir} is not on your PATH; add: export PATH=\"${install_dir}:\$PATH\"" ;;
  esac

  say "next: run 'bloodstream doctor' to verify Tailscale and OS permissions"
  say "host: run 'bloodstreamd' in your graphical session, then pair peers with 'bloodstream peers pair <peer>'"
}

main "$@"
