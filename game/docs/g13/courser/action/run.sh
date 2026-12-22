#!/bin/bash
# usage: run.sh name cam
set -e
cd /home/claude/scene && python3 scenes.py $1 $2 >/dev/null
rm -f /home/claude/scene/$1_$2/*.png
cd /home/claude/repo/game && timeout 280 /home/claude/Godot_v4.7-stable_linux.x86_64 --headless --path . -s tools/art/g13_courser_scene.gd -- --job=/home/claude/scene/$1_$2.job.json 2>&1 | grep -iE "error|SCENE"
cd /home/claude/scene && python3 comp_scene.py $1 $2
