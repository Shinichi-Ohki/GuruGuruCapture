#!/bin/bash
# GuruGuruCapture.app をソースから組み立てる（アドホック署名）。
#   scripts/build-app.sh                 ビルドして ./GuruGuruCapture.app を作る
#   scripts/build-app.sh --zip OUT.zip   さらに配布用 zip を作り、展開後の署名を検証する
# バージョン番号は AppBundle/Info.plist の CFBundleShortVersionString / CFBundleVersion。
#
# 署名ID: 環境変数 SIGN_ID > キーチェーンの "Apple Development" 証明書 > アドホック(-)。
# アドホック署名だと Designated Requirement が cdhash になり、ビルドのたびに
# 画面収録・アクセシビリティの許可（TCC）が外れる。Apple Development 証明書
# （無料の Personal Team で可）で署名すると DR が証明書ベースになり、許可が残る。
set -euo pipefail
cd "$(dirname "$0")/.."

APP=GuruGuruCapture.app
SIGN_ID="${SIGN_ID:-$(security find-identity -v -p codesigning | awk -F'"' '/Apple Development/ && !f {print $2; f=1}')}"
SIGN_ID="${SIGN_ID:--}"

swift build -c release
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/GuruGuruCapture "$APP/Contents/MacOS/GuruGuruCapture"
cp AppBundle/Info.plist "$APP/Contents/Info.plist"
cp AppBundle/GuruGuruCapture.icns "$APP/Contents/Resources/GuruGuruCapture.icns"
touch "$APP"  # cp だけでは .app 自体の mtime が変わらない
codesign --force --sign "$SIGN_ID" "$APP"
echo "built $APP (version $(plutil -extract CFBundleShortVersionString raw AppBundle/Info.plist))"
if [ "$SIGN_ID" = "-" ]; then
  echo "signed ad hoc: no Apple Development certificate found, so TCC permissions reset on every build" >&2
fi
codesign -dr - "$APP" 2>&1 | sed -n 's/^designated => /designated requirement: /p'

if [ "${1:-}" = "--zip" ]; then
  [ -n "${2:-}" ] || { echo "usage: $0 --zip OUT.zip" >&2; exit 64; }
  out="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
  stage="$(mktemp -d)"
  trap 'rm -rf "$stage"' EXIT
  # 外付けボリューム上の .app をそのまま固めると AppleDouble（._*）が混ざり、
  # 配布先で署名チェックを乱すので、拡張属性を落として APFS 上で署名し直してから固める。
  # 配布物はアドホック署名のまま（Apple Development 証明書の CN に入るメールアドレスを
  # 配布物に載せないため。公証できないので配布先の手間は変わらない）。
  ditto --norsrc --noextattr --noqtn "$APP" "$stage/$APP"
  find "$stage" -name '._*' -delete
  codesign --force --sign - "$stage/$APP"
  rm -f "$out"
  (cd "$stage" && ditto -c -k --norsrc --noextattr --keepParent "$APP" "$out")
  mkdir "$stage/check"
  ditto -x -k "$out" "$stage/check"
  codesign --verify --strict "$stage/check/$APP"
  if unzip -l "$out" | grep -q '/\._'; then echo "zip contains ._* files" >&2; exit 1; fi
  echo "zip $out (signature verified after unzip)"
fi
