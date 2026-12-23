#!/bin/bash
# GitHub Release を「draft で作成 → 全ファイルを添付 → 添付漏れを確認 → 公開」の順で作る。
#   scripts/release.sh draft   vX.Y.Z [NOTES.md]   ビルドして draft を作り、添付を確認する
#   scripts/release.sh publish vX.Y.Z              添付をもう一度確認してから公開し、検証する
# 環境変数 DRY_RUN=1 を付けると、draft では GitHub に何も作らずに事前チェックとビルドだけ行う。
#
# immutable releases が有効なリポジトリでは、公開した時点で添付ファイルとタグが固定され、
# release attestation が自動で作られる。公開後は添付を足せないので、draft の段階で全部そろえる。
# ビルドはローカルなので build provenance attestation は付かない（release attestation だけ）。
set -euo pipefail
cd "$(dirname "$0")/.."

usage() { echo "usage: $0 draft vX.Y.Z [NOTES.md] | publish vX.Y.Z" >&2; exit 64; }
die() { echo "release: $*" >&2; exit 1; }

cmd="${1:-}"; tag="${2:-}"
[[ "$cmd" == draft || "$cmd" == publish ]] || usage
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || usage

REPO="$(gh repo view --json nameWithOwner --jq .nameWithOwner)"
OUT_DIR=".build/release-assets/$tag"
# 配布物の一覧。増やすときはここに足す（添付の確認はこの一覧と完全一致を求める）。
ASSETS=("$OUT_DIR/GuruGuruCapture.zip")

# tag に対応するリリース（draft を含む）の JSON。なければ空。
release_json() {
  gh api "repos/$REPO/releases" --paginate --jq ".[] | select(.tag_name == \"$tag\")"
}

# リリースの添付が ASSETS と過不足なく一致し、サイズと sha256 も同じかを確かめる。
check_assets() {
  local json="$1" f name size digest remote_names local_names
  remote_names="$(jq -r '.assets[].name' <<<"$json" | sort)"
  local_names="$(for f in "${ASSETS[@]}"; do basename "$f"; done | sort)"
  [ "$remote_names" = "$local_names" ] ||
    die "attached files differ from the expected list
expected:
$local_names
attached:
$remote_names"
  for f in "${ASSETS[@]}"; do
    name="$(basename "$f")"
    size="$(stat -f %z "$f")"
    digest="sha256:$(shasum -a 256 "$f" | awk '{print $1}')"
    jq -e --arg n "$name" --argjson s "$size" --arg d "$digest" \
      '.assets[] | select(.name == $n and .size == $s and .digest == $d and .state == "uploaded")' \
      <<<"$json" >/dev/null || die "$name on GitHub does not match the local file (size $size, $digest)"
    printf 'ok  %s  %s bytes  %s\n' "$name" "$size" "$digest"
  done
}

if [ "$cmd" = draft ]; then
  notes="${3:-}"
  [ -z "$notes" ] || [ -f "$notes" ] || die "notes file not found: $notes"

  [ -z "$(git status --porcelain --untracked-files=no)" ] || die "tracked files have uncommitted changes"
  version="$(plutil -extract CFBundleShortVersionString raw AppBundle/Info.plist)"
  [ "v$version" = "$tag" ] || die "AppBundle/Info.plist is $version, not ${tag#v}"
  git fetch --quiet origin
  sha="$(git rev-parse HEAD)"
  git merge-base --is-ancestor "$sha" origin/main || die "HEAD $sha is not on origin/main (push and merge first)"
  [ -z "$(git ls-remote --tags origin "refs/tags/$tag")" ] || die "tag $tag already exists on origin"
  [ -z "$(release_json)" ] || die "a release (or draft) for $tag already exists"

  rm -rf "$OUT_DIR"; mkdir -p "$OUT_DIR"
  scripts/build-app.sh --zip "${ASSETS[0]}"
  for f in "${ASSETS[@]}"; do [ -s "$f" ] || die "missing build output $f"; done

  if [ "${DRY_RUN:-}" = 1 ]; then
    echo "DRY_RUN: would create draft $tag at $sha with: ${ASSETS[*]}"
    exit 0
  fi

  notes_args=(--generate-notes)
  [ -z "$notes" ] || notes_args=(--notes-file "$notes")
  # --draft なのでタグはまだ作られない（公開時に target のコミットへ作られる）。
  gh release create "$tag" "${ASSETS[@]}" -R "$REPO" --draft --title "$tag" --target "$sha" "${notes_args[@]}"
  json="$(release_json)"
  [ "$(jq -r .draft <<<"$json")" = true ] || die "release $tag is not a draft"
  check_assets "$json"
  echo "draft $tag created: $(jq -r .html_url <<<"$json")"
  echo "check it on GitHub, then run: $0 publish $tag"
  exit 0
fi

# publish
for f in "${ASSETS[@]}"; do [ -s "$f" ] || die "missing $f (run '$0 draft $tag' on this machine first)"; done
[ "$(gh api "repos/$REPO/immutable-releases" --jq .enabled)" = true ] ||
  die "release immutability is disabled for $REPO (Settings > Releases > Enable release immutability)"
json="$(release_json)"
[ -n "$json" ] || die "no draft release for $tag"
[ "$(jq -r .draft <<<"$json")" = true ] || die "release $tag is already published"
check_assets "$json"
id="$(jq -r .id <<<"$json")"
gh api -X PATCH "repos/$REPO/releases/$id" -F draft=false --jq '"published " + .html_url'

json="$(release_json)"
[ "$(jq -r .immutable <<<"$json")" = true ] || die "published, but the release is not immutable"
# attestation は公開直後に見えないことがあるので少し待って再試行する。
for i in 1 2 3 4 5 6; do
  if gh release verify "$tag" -R "$REPO"; then break; fi
  [ "$i" -lt 6 ] || die "gh release verify failed"
  sleep 10
done
for f in "${ASSETS[@]}"; do
  gh release verify-asset "$tag" "$f" -R "$REPO" || die "gh release verify-asset failed for $f"
done
# 改変したファイルでは検証が失敗することも確かめる。
tampered="$(mktemp -d)/$(basename "${ASSETS[0]}")"
cp "${ASSETS[0]}" "$tampered"; printf 'x' >>"$tampered"
if gh release verify-asset "$tag" "$tampered" -R "$REPO" >/dev/null 2>&1; then
  die "verify-asset accepted a tampered file"
fi
echo "tampered copy was rejected as expected"
rm -rf "$(dirname "$tampered")"
