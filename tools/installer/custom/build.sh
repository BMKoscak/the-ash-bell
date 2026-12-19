#!/usr/bin/env bash
# Builds the custom installer: ../ashbell_build/TheAshBell-<version>-Setup.exe
#   bash tools/installer/custom/build.sh 1.10.0
# Needs .NET Framework 4 csc.exe, Python 3 with Pillow, ffmpeg.
set -euo pipefail
VER="${1:?version}"
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
BUILD="$ROOT/../ashbell_build"
WORK="$BUILD/installer_work"
OUT="$BUILD/TheAshBell-$VER-Setup.exe"
rm -rf "${WORK:?}"; mkdir -p "$WORK/res"
python -I "$ROOT/tools/installer/custom/prep.py" "$ROOT" "$WORK/res" "$VER"
ffmpeg -y -loglevel error -i "$ROOT/audio/red_hollow_theme.wav" -t 150 -ac 2 -b:a 128k "$WORK/res/theme.mp3"
CSC="/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe"
R=""
for f in "$WORK"/res/*; do R="$R -resource:$(cygpath -w "$f"),$(basename "$f")"; done
MSYS_NO_PATHCONV=1 "$CSC" -nologo -target:winexe -optimize+ -platform:x64 \
  -win32icon:"$(cygpath -w "$ROOT/assets/brand/the_ash_bell.ico")" \
  -r:System.IO.Compression.dll -r:System.IO.Compression.FileSystem.dll -r:System.Windows.Forms.dll -r:System.Drawing.dll \
  -out:"$(cygpath -w "$WORK/setup_stub.exe")" $R "$(cygpath -w "$ROOT/tools/installer/custom/AshBellSetup.cs")"
python -I "$ROOT/tools/installer/custom/pack.py" "$WORK/setup_stub.exe" "$BUILD/windows" "$OUT"
ls -la "$OUT"
