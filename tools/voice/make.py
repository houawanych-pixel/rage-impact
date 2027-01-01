"""python3 tools/voice/make.py <myechovision/app> [part/of]  - speaks tools/voice/lines.json into assets/voice. A speech checker listens to every take and the clearest one is kept.
   Delete a file to have it made again. Extra: pip install pocketsphinx librosa"""
import sys, os, json, re, subprocess, difflib, numpy as np; sys.path.insert(0, os.path.dirname(__file__)); from speak import Speaker; import librosa; from pocketsphinx import Decoder
S = Speaker(sys.argv[1]); i, n = map(int, (sys.argv[2] if len(sys.argv) > 2 else '0/1').split('/')); out = 'assets/voice/'; os.makedirs(out, exist_ok=True); J = json.load(open('tools/voice/lines.json')); norm = lambda t: re.sub(r'[^a-z ]', '', t.lower()).split()
def hear(y):
    z = np.concatenate([np.zeros(4000), librosa.resample(y, orig_sr=24000, target_sr=16000), np.zeros(4000)]); d = Decoder(samprate=16000, loglevel='FATAL'); d.start_utt(); d.process_raw((np.clip(z, -1, 1) * 32000).astype('<i2').tobytes(), full_utt=True); d.end_utt(); h = d.hyp(); return h.hypstr if h else ''
jobs = [(c, k, d) for c, d in J.items() for k in ('intro', 'win', 'win2', 'big', 'boss') if k in d]
for c, k, d in jobs[i::n]:
    f = f'{out}{c if k == "boss" else c + "_" + k}.mp3'; want = norm(d[k]); best = None
    if os.path.exists(f): continue
    for seed in range(7 if len(want) < 4 else 5):
        y = S.say(d[k], d['voice'], seed); h = hear(y); sc = difflib.SequenceMatcher(None, ''.join(want), ''.join(norm(h))).ratio(); dur = len(y) / 24000; fair = .25 * len(want) + .5; sc -= max(0, dur / fair - 1.5) * .4 + max(0, .5 - dur / fair)
        if best is None or sc > best[0]: best = (sc, y, h, dur)
        if sc > .93: break
    p = d.get('pitch', 1); y = best[1]; y = y / abs(y).max() * .9; fx = f'asetrate={24000 * p},aresample=24000,atempo={min(1.12, 1 / p ** .6):.3f},' if p != 1 else ''; fx += 'aecho=0.8:0.5:40|75:0.18|0.1,' if k == 'boss' else ''
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '24000', '-ac', '1', '-i', '-', '-af', fx + 'silenceremove=start_periods=1:start_threshold=-42dB,areverse,silenceremove=start_periods=1:start_threshold=-46dB,areverse,loudnorm=I=-15:TP=-1.5:LRA=7,aresample=44100', '-ac', '1', '-b:a', '80k', f], input=y.astype('<f4').tobytes(), check=True); print(f'{best[0]:.2f} {best[3]:.1f}s {c} {k}: {d[k]}  <- {best[2]}', flush=True)
