#!/usr/bin/env python3
"""Passos do Jin a partir do pacote "Character Footsteps (Dirt & Grass) - Pack 1" (Nebula Audio, livre de royalties).
Corta o silêncio, junta em mono, iguala o volume e grava assets/sfx/passos/{piso}_{jeito}_{n}.ogg e data/passos.json;
também o mapa de onde é grama e onde é terra (data/passos_chao.bin). Uso: sons_passos.py pasta_do_pacote chao.png"""
import sys, os, re, glob, json, gzip, subprocess, numpy as np, cv2
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"; D = R + "assets/sfx/passos/"; os.makedirs(D, exist_ok=True)
for f in glob.glob(D + "*"): os.remove(f)
P = sys.argv[1]; SR = 44100
def le(f, af=""):
    x = subprocess.run(["ffmpeg", "-v", "error", "-i", f, *(["-af", af] if af else []), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True).stdout
    return np.frombuffer(x, np.float32).copy()
def grava(x, nome, dur):
    e = np.convolve(np.abs(x), np.ones(220) / 220, "same"); k = np.nonzero(e > e.max() * .06)[0]
    x = x[max(0, k[0] - 130):][:int(dur * SR)]
    n = len(x); f = np.ones(n); f[:90] = np.linspace(0, 1, 90); q = int(n * .45); f[-q:] *= np.cos(np.linspace(0, np.pi / 2, q)) ** 2; x = x * f
    # mesma força para todos: energia do corpo do passo, sem passar do teto
    rms = np.sqrt(np.mean(x[:int(.22 * SR)] ** 2)); x = x * (.085 / rms); x = np.tanh(x * 1.2) / 1.2
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", D + nome + ".ogg"], input=np.float32(x).tobytes(), check=True)
def pega(jeito, piso):
    L = sorted(glob.glob(glob.escape(P) + f"/{jeito}/{piso}/*.wav"), key=lambda f: ("short" in f.lower(), int(re.findall(r"(\d+)\.wav", f)[0])))
    return [f for f in L if "Pre Jump" not in f]
G = {}
def grupo(nome, L, dur, af=""):
    G[nome] = []
    for i, f in enumerate(L): grava(le(f, af), f"{nome}_{i}", dur); G[nome].append(f"{nome}_{i}.ogg")
for piso, p in (("Grass", "grama"), ("Dirt", "terra")):
    grupo(p + "_anda", pega("Walk", piso), .42); grupo(p + "_corre", pega("Run", piso), .40); grupo(p + "_cai", pega("Jump", piso), .60)
# o pacote só tem terra e grama: os outros pisos saem dos mesmos passos, com outro corpo
duro = pega("Hard Walk", "Dirt")
grupo("pedra", duro, .30, "asetrate=48000*1.16,aresample=44100,highpass=f=170,equalizer=f=2300:t=q:w=1:g=5,lowpass=f=6500")
grupo("madeira", duro, .34, "asetrate=48000*0.86,aresample=44100,lowpass=f=1500,equalizer=f=190:t=q:w=1.2:g=8,equalizer=f=520:t=q:w=2:g=4")
grupo("neve", pega("Hard Walk", "Grass"), .46, "asetrate=48000*0.80,aresample=44100,highpass=f=240,lowpass=f=4200,equalizer=f=1500:t=q:w=1:g=4")
json.dump(G, open(R + "data/passos.json", "w"), separators=(",", ":"))
# grama ou terra: a foto do chão do Bosque (chaofoto.gd: meia escala, começa em y -1024) e a textura do chão das Cataratas
def verde(im):
    im = cv2.GaussianBlur(im[..., :3].astype(np.float32), (0, 0), 5); return im[..., 1] > im[..., 2] * 1.02
v = verde(cv2.imread(sys.argv[2])); h, w = v.shape[0] // 8, v.shape[1] // 8
a = v[:h * 8, :w * 8].reshape(h, 8, w, 8).mean((1, 3)) > .5
c = verde(cv2.imread(R + "assets/catarata/catarata_chao.png", -1)); hc, wc = c.shape[0] // 16, c.shape[1] // 16
b = c[:hc * 16, :wc * 16].reshape(hc, 16, wc, 16).mean((1, 3)) > .5
with open(R + "data/passos_chao.bin", "wb") as f:                      # células de 16 px do mundo: w, h, bits; w, h, bits
    for m in (a, b): f.write(np.uint16([m.shape[1], m.shape[0]]).tobytes() + np.packbits(m.ravel(), bitorder="little").tobytes())
cv2.imwrite("/tmp/pisos.png", np.uint8(a) * 255); print({k: len(x) for k, x in G.items()}, a.shape, a.mean().round(2), b.shape, b.mean().round(2))
