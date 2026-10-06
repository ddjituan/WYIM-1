#!/usr/bin/env bash
# Release APK with Dart obfuscation, neutral build paths, and local symbol files.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$ROOT/.." && pwd)"
STAGE="/private/tmp/laicai_chat_rel"
STRIP_SCRIPT_DEFAULT="$(cd "$(dirname "$0")/../../../script" && pwd)/strip_release_apk.sh"

# Build from a short staging path so libapp.so does not embed the developer machine path.
if [[ "${LAICAI_CHAT_SKIP_STAGE:-}" != "1" ]]; then
  rm -rf "$STAGE"
  mkdir -p "$STAGE"
  rsync -a \
    --exclude '.git' \
    --exclude '**/build' \
    --exclude '**/.dart_tool' \
    --exclude 'im_demo/symbols' \
    --exclude 'laicai_chat/symbols' \
    "$REPO/" "$STAGE/"
  if [[ -d "$STAGE/im_demo" && ! -d "$STAGE/laicai_chat" ]]; then
    mv "$STAGE/im_demo" "$STAGE/laicai_chat"
  fi
  export LAICAI_CHAT_SKIP_STAGE=1
  export LAICAI_CHAT_SOURCE_REPO="$REPO"
  export LAICAI_CHAT_STRIP_SCRIPT="${LAICAI_CHAT_STRIP_SCRIPT:-$STRIP_SCRIPT_DEFAULT}"
  export NIM_FLUTTER_DIR="$STAGE"
  exec "$STAGE/laicai_chat/scripts/build_release_apk.sh"
fi

cd "$ROOT"

flutter pub get
flutter gen-l10n
dart run tool/obfuscate_l10n.dart

mkdir -p symbols
flutter build apk --release \
  --obfuscate \
  --split-debug-info=./symbols \
  --target-platform android-arm64

APK_OUT="$ROOT/build/app/outputs/flutter-apk/app-release.apk"
STRIP_SCRIPT="${LAICAI_CHAT_STRIP_SCRIPT:-$STRIP_SCRIPT_DEFAULT}"
IM_DEMO_DIR="$ROOT" bash "$STRIP_SCRIPT" "$APK_OUT"

if [[ -n "${LAICAI_CHAT_SOURCE_REPO:-}" ]]; then
  DEST_DIR="$LAICAI_CHAT_SOURCE_REPO/im_demo/build/app/outputs/flutter-apk"
  mkdir -p "$DEST_DIR"
  cp -f "$APK_OUT" "$DEST_DIR/app-release.apk"
  echo "Copied APK to $DEST_DIR/app-release.apk"
fi

echo "Done. Debug symbols: $ROOT/symbols (keep locally for crash deobfuscation)."
