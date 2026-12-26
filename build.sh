#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SDK="${ANDROID_SDK_ROOT:-/home/rtsfire/Android/Sdk}"
BT="$SDK/build-tools/36.0.0"
PLATFORM="$SDK/platforms/android-35/android.jar"
XPOSED="${XPOSED_API_JAR:-/tmp/opencode/tools/xposed-api-82.jar}"
BUILD="$ROOT/build"
OUT="$ROOT/AicyDeepSeek.apk"
KS="$ROOT/debug.keystore"

if [ ! -f "$PLATFORM" ]; then
  echo "android.jar not found: $PLATFORM" >&2
  exit 1
fi
if [ ! -f "$XPOSED" ]; then
  echo "Xposed API jar not found: $XPOSED" >&2
  exit 1
fi

rm -rf "$BUILD"
mkdir -p "$BUILD/gen" "$BUILD/classes" "$BUILD/dex"

echo "[1/7] aapt2 compile"
"$BT/aapt2" compile --dir "$ROOT/res" -o "$BUILD/res.zip"

echo "[2/7] aapt2 link"
"$BT/aapt2" link \
  -o "$BUILD/base.apk" \
  -I "$PLATFORM" \
  --manifest "$ROOT/AndroidManifest.xml" \
  -R "$BUILD/res.zip" \
  --auto-add-overlay \
  -A "$ROOT/assets" \
  --java "$BUILD/gen" \
  --min-sdk-version 23 \
  --target-sdk-version 28 \
  --version-code 2 \
  --version-name 1.1.0

echo "[3/7] javac"
find "$ROOT/src" "$BUILD/gen" -name '*.java' > "$BUILD/sources.txt"
javac -encoding UTF-8 -source 8 -target 8 -Xlint:-options \
  -classpath "$PLATFORM:$XPOSED" \
  -d "$BUILD/classes" \
  @"$BUILD/sources.txt"

echo "[4/7] d8"
find "$BUILD/classes" -name '*.class' > "$BUILD/classes.txt"
"$BT/d8" --release --min-api 23 --lib "$PLATFORM" --lib "$XPOSED" \
  --output "$BUILD/dex" \
  @"$BUILD/classes.txt"

echo "[5/7] package classes.dex"
python3 - "$BUILD/base.apk" "$BUILD/dex/classes.dex" "$BUILD/unsigned.apk" <<'PY'
import sys, zipfile
apk, dex, out = sys.argv[1], sys.argv[2], sys.argv[3]
with zipfile.ZipFile(apk, 'r') as zin, zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as zout:
    for item in zin.infolist():
        zout.writestr(item, zin.read(item.filename))
    zout.write(dex, 'classes.dex')
PY

echo "[6/7] zipalign"
"$BT/zipalign" -f 4 "$BUILD/unsigned.apk" "$BUILD/aligned.apk"

echo "[7/7] sign"
if [ ! -f "$KS" ]; then
  keytool -genkeypair -keystore "$KS" -storetype PKCS12 \
    -storepass android -keypass android -alias aicydeepseek \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Aicy DeepSeek, OU=Personal, O=RTSFire, C=CN" >/dev/null 2>&1
fi
"$BT/apksigner" sign \
  --ks "$KS" --ks-pass pass:android --key-pass pass:android \
  --ks-key-alias aicydeepseek \
  --v1-signing-enabled true --v2-signing-enabled true \
  --out "$OUT" "$BUILD/aligned.apk"

echo
echo "built: $OUT"
"$BT/apksigner" verify --print-certs "$OUT" | head -5
ls -l "$OUT"