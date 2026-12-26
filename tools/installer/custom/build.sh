#!/usr/bin/env bash
# Builds the online installer: ../ashbell_build/TheAshBell-<version>-Setup.exe (a few MB) and the game data it
# downloads: ../ashbell_build/online/TheAshBell-<version>-data-N.bin, which go on the GitHub release v<version>.
#   bash tools/installer/custom/build.sh 3.0.0           (add "keep" to reuse data that is already packed)
# Needs .NET Framework 4 csc.exe, Python 3 with Pillow, ffmpeg.
set -euo pipefail
VER="${1:?version}"
ROOT="$(cd "$(dirname "$0")/../../.." && pwd -W)"
BUILD="$ROOT/../ashbell_build"
WORK="$BUILD/installer_work"
OUT="$BUILD/TheAshBell-$VER-Setup.exe"
BASE="https://github.com/BMKoscak/the-ash-bell/releases/download/v$VER/"
rm -rf "${WORK:?}"; mkdir -p "$WORK/res" "$BUILD/online"
if [ "${2:-}" != keep ]; then
  rm -f "$BUILD"/online/TheAshBell-*-data-*.bin
  python -I "$ROOT/tools/installer/custom/pack.py" "$BUILD/windows" "$BUILD/online" "$VER" "$BASE" "$BUILD/online/manifest.txt"
fi
cp "$BUILD/online/manifest.txt" "$WORK/res/manifest.txt"
python -I "$ROOT/tools/installer/custom/prep.py" "$ROOT" "$WORK/res" "$VER"
ffmpeg -y -loglevel error -i "$ROOT/audio/red_hollow_theme.wav" -t 90 -af "afade=t=out:st=86:d=4" -ac 2 -b:a 96k "$WORK/res/theme.mp3"
CSC="/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe"
R=""
for f in "$WORK"/res/*; do R="$R -resource:$(cygpath -w "$f"),$(basename "$f")"; done
MSYS_NO_PATHCONV=1 "$CSC" -nologo -target:winexe -optimize+ -platform:x64 \
  -win32icon:"$(cygpath -w "$ROOT/assets/brand/the_ash_bell.ico")" \
  -r:System.Windows.Forms.dll -r:System.Drawing.dll \
  -out:"$(cygpath -w "$OUT")" $R "$(cygpath -w "$ROOT/tools/installer/custom/AshBellSetup.cs")"
ls -la "$OUT" "$BUILD/online"
