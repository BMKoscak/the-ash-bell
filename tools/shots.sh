#!/bin/bash
# tools/shots.sh <name> <chapter> "shot" ... : muted free-camera stills + a contact sheet
# Heights are above ground (CAP_REL). Writes $SCRATCH/<name>.jpg
S="C:/Users/kBen/AppData/Local/Temp/claude/s/251986338258/scratchpad"
N=$1; CH=$2; shift 2
rm -rf "$S/$N"; mkdir -p "$S/$N"
CAP_REL=1 timeout 500 ~/Desktop/Godot_v4.8-stable_win64.exe --audio-driver Dummy --path . res://tools/capture_shots.tscn -- "$S/$N" $CH "$@" 2>&1 | grep -E "SCRIPT ERROR|ERROR: .*res://|Parse" | head -8
python -I -c "
import sys,glob
from PIL import Image
fs=sorted(glob.glob(sys.argv[1]+'/*.jpg'))
n=len(fs); cols=2 if n<=4 else 3; rows=(n+cols-1)//cols
W=Image.new('RGB',(cols*640,rows*360))
for i,f in enumerate(fs): W.paste(Image.open(f).convert('RGB').resize((640,360)),((i%cols)*640,(i//cols)*360))
W.save(sys.argv[2],quality=85); print('sheet',n)" "$S/$N" "$S/$N.jpg"
