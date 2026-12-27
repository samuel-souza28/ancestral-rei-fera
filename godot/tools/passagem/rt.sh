# uso: rt.sh JOGO SO pasta
G=/home/claude/godot_bin/Godot_v4.8-stable_linux.x86_64; cd /home/claude/samuel-souza28/ancestral-rei-fera/godot
rm -rf /tmp/$3 /tmp/cj_$3; mkdir -p /tmp/$3 /tmp/cj_$3; HOME=/tmp/cj_$3 XDG_DATA_HOME=/tmp/cj_$3 SO=$2 JOGO=$1 PONTOS="$PONTOS" timeout ${4:-540} xvfb-run -a -s "-screen 0 ${RES:-1574x768}x24" $G --path . --rendering-driver opengl3 --resolution ${RES:-1574x768} --fixed-fps 15 -- --menutest=/tmp/$3 > /tmp/$3.log 2>&1; grep -aE "^ok|ERRO |FIM|SCRIPT|Parse|at: .*gd|luta|marg" /tmp/$3.log | head -90
