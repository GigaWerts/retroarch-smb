#!/usr/bin/env bash
# Build RetroArch SMB (Android armv7) from upstream + this patch.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${1:-$PWD/retroarch}"

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
NDK_VERSION="${NDK_VERSION:-29.0.14206865}"
NDK="${NDK_DIR:-$SDK/ndk/$NDK_VERSION}"
JAVA_HOME="${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk-amd64}"

if [ ! -d "$NDK" ]; then
  echo "NDK not found at $NDK" >&2
  echo "Install it with: sdkmanager \"ndk;$NDK_VERSION\"" >&2
  exit 1
fi
if [ ! -d "$SDK/platforms/android-36" ]; then
  echo "android-36 platform not found at $SDK" >&2
  exit 1
fi

if [ ! -d "$TARGET/.git" ]; then
  echo "Cloning RetroArch into $TARGET ..."
  git clone --depth 1 https://github.com/libretro/RetroArch.git "$TARGET"
fi

cd "$TARGET"
if ! git diff --quiet -- frontend/drivers/platform_unix.c; then
  echo "Patch already applied; continuing."
else
  git apply "$HERE/patches/retroarch-smb.patch"
fi

cat > pkg/android/phoenix/local.properties <<EOF
ndk.dir=$NDK
sdk.dir=$SDK
EOF

cd pkg/android/phoenix
export JAVA_HOME ANDROID_HOME="$SDK" ANDROID_SDK_ROOT="$SDK"
./gradlew --console=plain assembleRa32Release

APK="$(find build/outputs/apk/ra32 -name '*.apk' | head -1)"
echo
echo "APK: $TARGET/pkg/android/phoenix/$APK"
