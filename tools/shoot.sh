#!/bin/sh
# Usage: tools/shoot.sh <out_dir> <chapter>   (muted capture + contact sheet)
cd "$(dirname "$0")/.."
mkdir -p "$1"; rm -f "$1"/*.jpg
ASHBELL_WINDOWED=1 timeout 240 ~/Desktop/Godot_v4.8-stable_win64.exe --audio-driver Dummy --path . res://tools/capture_game.tscn -- "$1" "$2" 2>&1 | grep -E "ERROR|SCRIPT|saved" | grep -v "leaked\|resources still" | head -20
python -c "
from PIL import Image; import glob,sys
fs=sorted(glob.glob(sys.argv[1]+'/*.jpg')); ims=[Image.open(f).resize((800,450)) for f in fs]
W=Image.new('RGB',(1600,450*((len(ims)+1)//2)))
for i,im in enumerate(ims): W.paste(im,((i%2)*800,(i//2)*450))
W.save(sys.argv[1]+'/../sheet_'+sys.argv[2]+'.jpg',quality=85)" "$1" "$2"
