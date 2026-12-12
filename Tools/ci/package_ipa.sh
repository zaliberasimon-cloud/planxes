#!/bin/bash
# Signiert App und Erweiterungen ad hoc mit ihren Entitlements und packt eine IPA.
# Sideloadly übernimmt die Entitlements aus dieser Signatur und signiert mit der Apple-ID neu.
set -euo pipefail
APP="$1"
OUT="$2"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

for APPEX in "$APP"/PlugIns/*.appex; do
  [ -e "$APPEX" ] || continue
  codesign --force --sign - --timestamp=none \
    --entitlements "$ROOT/Widgets/PlanxesWidgets.entitlements" "$APPEX"
done
codesign --force --sign - --timestamp=none \
  --entitlements "$ROOT/App/Planxes.entitlements" "$APP"
ENT="$(codesign -d --entitlements - --xml "$APP" 2>/dev/null || true)"
echo "$ENT"
if ! grep -q "com.apple.developer.healthkit" <<<"$ENT" || ! grep -q "group.com.planxes.app" <<<"$ENT"; then
  echo "::error::Entitlements fehlen in der Signatur" >&2
  exit 1
fi

WORK="$(mktemp -d)"
mkdir -p "$WORK/Payload"
cp -R "$APP" "$WORK/Payload/"
(cd "$WORK" && zip -qry Planxes.ipa Payload)
mkdir -p "$(dirname "$OUT")"
mv "$WORK/Planxes.ipa" "$OUT"
ls -lh "$OUT"
