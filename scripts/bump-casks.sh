#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
RENDER_SCRIPT="${SCRIPT_DIR}/render-cask.sh"

# Static table of all 6 PopGun games.
# Format: cask|repo|app_name|desc|zap_paths (colon-separated)
GAMES=(
  "popgun-arena|Open-Makers/popgun-space-arena-godot|PopGun Arena|Standalone test game for the PopGun Multiplayer Engine (no Godot required)|~/Library/Application Support/Godot/app_userdata/PopGun Arena"
  "galleon-blacktide|Open-Makers/popgun-galleon-blacktide|Galleon Blacktide|18th-century 3-deck pirate ship Arena FPS powered by PopGun (no Godot required)|~/Library/Application Support/Godot/app_userdata/Galleon Blacktide"
  "new-nassau|Open-Makers/popgun-new-nassau|New Nassau|18th-century Caribbean pirate voxel sandbox powered by PopGun (no Godot required)|~/Library/Application Support/Godot/app_userdata/New Nassau"
  "popgun-arena-unity|Open-Makers/popgun-space-arena-unity|PopGun Arena Unity|Standalone Unity 6 Space Arena multiplayer game powered by PopGun|~/Library/Application Support/Open-Makers/PopGun Arena Unity:~/Library/Logs/Open-Makers/PopGun Arena Unity:~/Library/Preferences/gg.maxc.popgun.arena.unity.plist:~/Library/Saved Application State/gg.maxc.popgun.arena.unity.savedState"
  "popgun-arena-unreal|Open-Makers/popgun-space-arena-unreal|PopGun Arena Unreal|Standalone Unreal Engine 5 Space Arena multiplayer game powered by PopGun|~/Library/Application Support/Epic/SpaceArena:~/Library/Logs/SpaceArena:~/Library/Preferences/gg.maxc.popgun.arena.unreal.plist:~/Library/Saved Application State/gg.maxc.popgun.arena.unreal.savedState"
  "rift-of-runes|Open-Makers/popgun-rift-of-runes|Rift of Runes|Standalone Unreal Engine 5 3-lane MOBA powered by PopGun|~/Library/Application Support/Epic/MobaArena:~/Library/Logs/MobaArena:~/Library/Preferences/gg.maxc.popgun.rift-of-runes.plist:~/Library/Saved Application State/gg.maxc.popgun.rift-of-runes.savedState"
)

semver_gt() {
  local a="$1" b="$2"
  local a_maj a_min a_pat b_maj b_min b_pat
  IFS='.' read -r a_maj a_min a_pat <<< "$a"
  IFS='.' read -r b_maj b_min b_pat <<< "$b"
  (( 10#$a_maj > 10#$b_maj )) && return 0
  (( 10#$a_maj < 10#$b_maj )) && return 1
  (( 10#$a_min > 10#$b_min )) && return 0
  (( 10#$a_min < 10#$b_min )) && return 1
  (( 10#$a_pat > 10#$b_pat )) && return 0
  return 1
}

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

mkdir -p "${ROOT_DIR}/Casks"

for entry in "${GAMES[@]}"; do
  IFS='|' read -r cask repo app_name desc zap_colon <<< "$entry"
  printf 'Checking %s (%s)...\n' "$cask" "$repo"

  release_json="${tmp_dir}/${cask}-release.json"
  err_file="${tmp_dir}/${cask}-err.txt"
  if ! gh api "repos/${repo}/releases/latest" >"$release_json" 2>"$err_file"; then
    if grep -q 'HTTP 404' "$err_file"; then
      printf '  skip: no published release yet for %s\n' "$repo"
      continue
    fi
    cat "$err_file" >&2
    exit 1
  fi

  is_draft="$(jq -r '.draft' "$release_json")"
  is_prerelease="$(jq -r '.prerelease' "$release_json")"
  if [[ "$is_draft" != "false" || "$is_prerelease" != "false" ]]; then
    printf '  skip: latest release for %s is draft=%s prerelease=%s\n' "$repo" "$is_draft" "$is_prerelease"
    continue
  fi

  tag="$(jq -r '.tag_name // ""' "$release_json")"
  if [[ ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    printf 'error: invalid release tag "%s" in %s\n' "$tag" "$repo" >&2
    exit 1
  fi
  version="${tag#v}"

  cask_path="${ROOT_DIR}/Casks/${cask}.rb"
  if [[ -f "$cask_path" ]]; then
    existing_ver="$(sed -n 's/^[[:space:]]*version "\([^"]*\)"/\1/p' "$cask_path" | head -n 1)"
    if [[ "$existing_ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && semver_gt "$existing_ver" "$version"; then
      printf '  skip: existing cask %s (%s) is newer than %s\n' "$cask" "$existing_ver" "$version"
      continue
    fi
  fi

  asset_name="${cask}-${tag}-macos.zip"
  api_digest="$(jq -r --arg name "$asset_name" '.assets[] | select(.name == $name) | .digest // ""' "$release_json" | head -n 1)"
  sums_url="$(jq -r '.assets[] | select(.name == "SHA256SUMS.txt") | .browser_download_url // ""' "$release_json" | head -n 1)"

  if [[ -z "$api_digest" || -z "$sums_url" ]]; then
    printf 'error: release %s in %s is missing %s (digest) or SHA256SUMS.txt\n' "$tag" "$repo" "$asset_name" >&2
    exit 1
  fi

  if [[ ! "$api_digest" =~ ^sha256:[0-9a-f]{64}$ ]]; then
    printf 'error: invalid API asset digest "%s" for %s in %s\n' "$api_digest" "$asset_name" "$repo" >&2
    exit 1
  fi

  expected_prefix="https://github.com/${repo}/releases/download/${tag}/"
  if [[ "$sums_url" != "${expected_prefix}"* ]]; then
    printf 'error: unexpected SHA256SUMS.txt URL "%s" for %s\n' "$sums_url" "$repo" >&2
    exit 1
  fi

  sums_file="${tmp_dir}/${cask}-SHA256SUMS.txt"
  curl -fsSL --retry 3 --retry-delay 2 "$sums_url" -o "$sums_file"

  sums_sha="$(awk -v target="$asset_name" '
    {
      file = $2
      sub(/^\.\//, "", file)
      if (file == target) {
        print tolower($1)
        exit
      }
    }
  ' "$sums_file")"

  if [[ ! "$sums_sha" =~ ^[0-9a-f]{64}$ ]]; then
    printf 'error: missing or invalid SHA-256 for %s in SHA256SUMS.txt of %s@%s\n' "$asset_name" "$repo" "$tag" >&2
    exit 1
  fi

  if [[ "sha256:${sums_sha}" != "$api_digest" ]]; then
    printf 'error: SHA-256 mismatch for %s in %s@%s\n  SHA256SUMS.txt: sha256:%s\n  API digest:     %s\n' \
      "$asset_name" "$repo" "$tag" "$sums_sha" "$api_digest" >&2
    exit 1
  fi

  zap_args=()
  IFS=':' read -r -a zap_list <<< "$zap_colon"
  for z in "${zap_list[@]}"; do
    zap_args+=(--zap-trash "$z")
  done

  tmp_cask="${tmp_dir}/${cask}.rb"
  "$RENDER_SCRIPT" \
    --version "$tag" \
    --sha256 "$sums_sha" \
    --repo "$repo" \
    --cask "$cask" \
    --slug "$cask" \
    --app-name "$app_name" \
    --desc "$desc" \
    "${zap_args[@]}" \
    --out "$tmp_cask"

  chmod 0644 "$tmp_cask"
  mv "$tmp_cask" "$cask_path"

  ruby -c "$cask_path" >/dev/null
  if command -v brew >/dev/null 2>&1; then
    brew style "$cask_path"
  fi
  printf '  updated %s -> %s (sha256 %s)\n' "$cask" "$version" "$sums_sha"
done
