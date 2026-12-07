#!/usr/bin/env bash
# Point each channel in sources.json at the newest Ardia release that ships a
# Linux tarball. Releases are scanned newest first with drafts skipped:
#   stable  - the first non-prerelease carrying the asset
#   nightly - the first `v*` prerelease carrying the asset; engine builds use
#             other tag prefixes and are skipped
# The hash comes from upstream's .sha256 sidecar, so tarballs are never
# downloaded.
#
# Needs: gh (authenticated, or GH_TOKEN set), jq, nix.
# Prints `<channel> <version>` on stdout for each channel that changed.
set -euo pipefail
cd "$(dirname "$0")"

repo=${ARDIA_REPO:-ardia-browser/ardia}
asset_re='^Ardia-.*-linux-x64\.tar\.xz$'

releases=$(gh api "repos/$repo/releases?per_page=100")
current=$(cat sources.json 2>/dev/null || echo '{}')
next=$current

for channel in stable nightly; do
  release=$(jq --arg re "$asset_re" --arg channel "$channel" '
    [.[] | select(.draft | not)
         | select(if $channel == "stable" then (.prerelease | not)
                  else .prerelease and (.tag_name | startswith("v")) end)
         | select(any(.assets[]; .name | test($re)))][0]
    | if . == null then null else
        {tag: .tag_name,
         url: (.assets[] | select(.name | test($re)) | .browser_download_url)}
      end' <<<"$releases")

  if [[ -z $release || $release == null ]]; then
    echo "update.sh: no $channel release of $repo has a Linux tarball" >&2
    exit 1
  fi

  tag=$(jq -r .tag <<<"$release")
  url=$(jq -r .url <<<"$release")
  version=${tag#v}

  if [[ $(jq -r --arg c "$channel" '.[$c].version // empty' <<<"$current") == "$version" ]]; then
    continue
  fi

  hex=$(curl -fsSL "$url.sha256" | awk '{print $1}')
  if [[ ! $hex =~ ^[0-9a-f]{64}$ ]]; then
    echo "update.sh: $url.sha256 is not a SHA-256 digest" >&2
    exit 1
  fi
  hash=$(nix hash convert --hash-algo sha256 --to sri "$hex")

  next=$(jq --arg c "$channel" --arg version "$version" --arg url "$url" --arg hash "$hash" \
    '.[$c] = {version: $version, url: $url, hash: $hash}' <<<"$next")
  echo "$channel $version"
done

if [[ $next != "$current" ]]; then
  jq '{stable, nightly}' <<<"$next" > sources.json
fi
