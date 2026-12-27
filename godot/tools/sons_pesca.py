"""Sons da pesca, cortados do áudio do vídeo do Samuel (som.wav, mono 44,1 kHz): vara indo para trás, arremesso, fisgada e carretel (em volta sem emenda).
Uso: python3 tools/sons_pesca.py som.wav"""
import numpy as np, wave, subprocess, sys
w = wave.open(sys.argv[1]); R = w.getframerate(); a = np.frombuffer(w.readframes(w.getnframes()), np.int16) / 32768.
def corte(i, f, pico, e=.012, s=.05):
    x = a[int(i * R):int(f * R)].copy(); n, m = int(e * R), int(s * R); x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 1.5; return x / np.abs(x).max() * pico
def poe(n, x): wave_ = (np.clip(x, -1, 1) * 32767).astype('<i2').tobytes(); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', f'assets/sfx/{n}.ogg'], input=wave_, check=True); print(n, round(len(x) / R, 2), 's')
poe('pesca_vai', corte(1.18, 1.44, .55)); poe('pesca_lanca', corte(1.44, 1.80, .85)); poe('pesca_fisga', corte(4.32, 4.60, .9))
i, f, c = int(4.66 * R), int(5.26 * R), int(.07 * R); x = a[i:f + c].copy(); k = np.linspace(0, np.pi / 2, c); x[:c] = x[:c] * np.sin(k) + x[f - i:] * np.cos(k); x = x[:f - i]; poe('pesca_carretel', x / np.percentile(np.abs(x), 99.7) * .62)
poe('pesca_carretel_fim', corte(5.20, 5.72, .6))
