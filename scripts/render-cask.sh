#!/bin/bash
set -euo pipefail

usage() {
  printf 'Usage: %s --version <vX.Y.Z> --sha256 <hex> --repo <owner/repo> --out <cask.rb> [--cask <token>] [--slug <slug>] [--app-name <name>] [--desc <desc>] [--zap-trash <path>]...\n' "${0##*/}" >&2
}

version=""
sha256=""
repo="Open-Makers/popgun-godot-sdk"
outfile=""
cask_token="popgun-arena"
slug="popgun-arena"
app_name="PopGun Arena"
desc="Standalone test game for the PopGun Multiplayer Engine (no Godot required)"
zap_trash_paths=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version)
      version="${2:-}"
      shift 2
      ;;
    --sha256)
      sha256="${2:-}"
      shift 2
      ;;
    --repo)
      repo="${2:-}"
      shift 2
      ;;
    --out)
      outfile="${2:-}"
      shift 2
      ;;
    --cask)
      cask_token="${2:-}"
      shift 2
      ;;
    --slug)
      slug="${2:-}"
      shift 2
      ;;
    --app-name)
      app_name="${2:-}"
      shift 2
      ;;
    --desc)
      desc="${2:-}"
      shift 2
      ;;
    --zap-trash)
      zap_trash_paths+=("${2:-}")
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage
      exit 2
      ;;
  esac
done

if [[ -z "$version" || -z "$sha256" || -z "$outfile" ]]; then
  usage
  exit 2
fi

clean_version="${version#v}"
mkdir -p "$(dirname "$outfile")"

if [[ "${#zap_trash_paths[@]}" -eq 0 ]]; then
  zap_stanza="  zap trash: \"~/Library/Application Support/Godot/app_userdata/${app_name}\""
elif [[ "${#zap_trash_paths[@]}" -eq 1 ]]; then
  zap_stanza="  zap trash: \"${zap_trash_paths[0]}\""
else
  zap_stanza="  zap trash: ["
  for zp in "${zap_trash_paths[@]}"; do
    zap_stanza+=$'\n'"    \"${zp}\","
  done
  zap_stanza+=$'\n'"  ]"
fi

cat > "$outfile" <<EOF
cask "${cask_token}" do
  version "${clean_version}"
  sha256 "${sha256}"

  url "https://github.com/${repo}/releases/download/v#{version}/${slug}-v#{version}-macos.zip"
  name "${app_name}"
  desc "${desc}"
  homepage "https://github.com/${repo}"

  depends_on :macos

  app "${app_name}.app"

  postflight_steps do
    run "/usr/bin/xattr",
        args:         ["-dr", "com.apple.quarantine", "{{appdir}}/${app_name}.app"],
        must_succeed: false
  end

${zap_stanza}

  caveats <<~EOS
    ${app_name} is currently ad-hoc signed. If macOS Gatekeeper blocks launch:
      xattr -cr "#{appdir}/${app_name}.app"
    or open System Settings -> Privacy & Security -> Open Anyway.
  EOS
end
EOF

printf 'Rendered Homebrew Cask: %s\n' "$outfile"
