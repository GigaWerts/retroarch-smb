# RetroArch SMB (Android armv7)

Personal build of RetroArch for 32-bit Android (armeabi-v7a) with SMB2/3 support,
installable alongside the official RetroArch.

- Package: `com.retroarch.ra32` (the official app uses `com.retroarch`)
- Label: **RetroArch SMB**
- Version: `1.22.2_GIT`
- Base: upstream `libretro/RetroArch` master, commit `d2a30bc` (2026-12-13)
- minSdk 21, targetSdk 36
- Signing: debug (release without `RELEASE_STORE_FILE`)

## Why this build exists

Upstream RetroArch already contains SMB2/3 support:

- `libretro-common/net/net_smb2.c` (built-in SMB2/3 client)
- `libretro-common/net/net_krb5.c`
- `libretro-common/vfs/vfs_implementation_smb.c`
- UI: `menu_displaylist_build_smb_root` and the `smb_client_*` settings
- Build flag: `HAVE_RETROSMB=1`

The official Android 1.21.0 APK does not compile that code (no SMB strings in
the shipped native library). The master `Android.mk` already enables
`HAVE_RETROSMB=1`, so a current master build gets SMB without writing a new
client.

## Changes in this build

1. `pkg/android/phoenix-common/jni/Android.mk`
   - `HAVE_CORE_SIGNATURES := 0`
   - `HAVE_CORE_LOAD_CHECK := 0`
   (personal build; allows unsigned cores)
2. `frontend/drivers/platform_unix.c`
   - allows cores sideloaded under `/data/local/tmp/` (the Android path check
     used to accept only the app's own folders)
3. `pkg/android/phoenix/src/release/AndroidManifest.xml`
   - exposes `CoreSideloadActivity` in release builds, so cores can be
     installed over ADB
4. `pkg/android/phoenix/build.gradle`
   - `ra32` flavor label: **RetroArch SMB**
5. `configuration.c`
   - accepts `smb://` and `nfs://` save/savestate directories during config
     load (the local directory check runs before the SMB client is ready)

The full patch is in `patches/retroarch-smb.patch`.

## Build requirements

- Linux x86_64, about 10 GB free
- JDK 21
- Android SDK: `platforms;android-36`, `build-tools;36.0.0`
- NDK: `29.0.14206865` (the project's `ndkVersion`)

```bash
export JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
export ANDROID_HOME=$HOME/Android/Sdk
yes | "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" --licenses
yes | "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" \
  "ndk;29.0.14206865" "platforms;android-36" "build-tools;36.0.0"
```

## Build

```bash
./build.sh /path/to/retroarch
```

Or manually:

```bash
git clone --depth 1 https://github.com/libretro/RetroArch.git retroarch
cd retroarch
git apply /path/to/patches/retroarch-smb.patch
cat > pkg/android/phoenix/local.properties <<EOF
ndk.dir=$HOME/Android/Sdk/ndk/29.0.14206865
sdk.dir=$HOME/Android/Sdk
EOF
cd pkg/android/phoenix
JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64 ./gradlew assembleRa32Release
```

APK: `pkg/android/phoenix/build/outputs/apk/ra32/release/phoenix-ra32-release.apk`

## Device installation

```bash
adb install -r -g phoenix-ra32-release.apk
adb shell appops set com.retroarch.ra32 MANAGE_EXTERNAL_STORAGE allow
```

`com.retroarch.ra32` coexists with the official `com.retroarch`.
To remove it: `adb uninstall com.retroarch.ra32` (the official app is not
affected).

## Cores

Without the UI (through `CoreSideloadActivity`, which copies to
`/data/user/0/com.retroarch.ra32/cores/`):

```bash
adb shell am start -n com.retroarch.ra32/com.retroarch.browser.debug.CoreSideloadActivity \
  -e LIBRETRO /data/local/tmp/fceumm_libretro_android.so
adb shell am start -n com.retroarch.ra32/com.retroarch.browser.debug.CoreSideloadActivity \
  -e LIBRETRO /data/local/tmp/snes9x2010_libretro_android.so
adb shell am start -n com.retroarch.ra32/com.retroarch.browser.debug.CoreSideloadActivity \
  -e LIBRETRO /data/local/tmp/pcsx_rearmed_libretro_android.so
```

In the UI: **Load Core → Install or Restore a Core** (reads the Downloads
folder).

## SMB

Config file: `/sdcard/Android/data/com.retroarch.ra32/files/retroarch.cfg`

```ini
smb_client_enable = "true"
smb_client_server_address = "<server>"
smb_client_share = "SHARE"
smb_client_subdir = ""
smb_client_auth_mode = "1"
```

Guest read-only example (Samba `map to guest = Bad User`, SMB2+).
In the app: **Load Content → `smb://<server>/SHARE`**.

For authenticated shares, configure `smb_client_username`,
`smb_client_password` and the authentication mode in
**Settings → Network → SMB Client**. The client uses one credential set at a
time; use a single SMB account with access to all required shares, or change
the settings when switching shares. Credentials are stored in the app config
on the device, so use a dedicated SMB account and do not reuse an important
password.

For save directories, use a literal space in the path, not URL encoding
(for example `smb://<server>/<SHARE>/Saves/retroarch saves`). After changing
directory settings, quit through **Quit RetroArch** so the config is written;
force-stopping the app may discard the change.

## Measured results (user hardware)

- Cartridge content over SMB: opened and ran normally.
- Disc content over SMB: **59.9 fps**
  - frame p95: **16.72 ms**, maximum 16.7 ms
  - CPU: ~36–50%
  - SMB3_11, user `nobody` (guest), ~15 MB read during the level
- Worked on both 5 GHz (RSSI -23) and 2.4 GHz (RSSI -60) Wi-Fi.

## Notes

- Disc content performs random reads; 5 GHz Wi-Fi is recommended.
- The official app remains installed as a fallback.
- Upstream code is GPLv3; this repository contains only the patch and
  instructions.

## Credits and license

- **RetroArch** and **libretro** — upstream code under **GPLv3**, from
  <https://github.com/libretro/RetroArch> (base commit `d2a30bc`).
- **Android NDK / SDK**, **Gradle** and other build tools belong to their
  respective projects and licenses.
- This repository contains only the patch and the instructions; the derived
  code remains under GPLv3.
- Trademarks, characters and other intellectual property mentioned belong to
  their respective owners; this project has no affiliation with or endorsement
  from them.

## Usage notice

Personal, **non-commercial** project. Not intended for sale, resale or
commercial distribution. Provided "as is", without warranty. It has no
affiliation with or endorsement from the projects or owners mentioned.

## AI usage

Part of this project was created, reviewed or documented with the help of AI
tools, including **OpenCode**.
