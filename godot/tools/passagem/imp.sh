cd /home/claude/samuel-souza28/ancestral-rei-fera/godot
timeout 900 /home/claude/godot_bin/Godot_v4.8-stable_linux.x86_64 --headless --path . --import > /tmp/imp.log 2>&1; grep -iE "error" /tmp/imp.log | head -5
