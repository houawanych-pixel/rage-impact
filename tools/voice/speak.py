"""Speaks lines with the cloned voices of My Echo Vision, on this computer: free, nothing uploaded.
   Needs a clone of houawanych-pixel/myechovision (voice model and samples) and: pip install onnxruntime sentencepiece numpy soxr
   Same steps as app/vendor/pocket-voice/inference-worker.js (Pocket TTS, Kyutai, CC BY 4.0)."""
import json, subprocess, numpy as np, onnxruntime as ort, sentencepiece as spm
T = {'float32': np.float32, 'int64': np.int64, 'bool': np.bool_}
class Speaker:
    def __init__(s, app):
        s.app = app; d = app + '/models/onnx/english_2026-04/'; s.b = json.load(open(d + 'bundle.json')); so = ort.SessionOptions(); so.log_severity_level = 3
        S = lambda n: ort.InferenceSession(d + n + '_int8.onnx', so, providers=['CPUExecutionProvider'])
        s.enc, s.txt, s.main, s.flow, s.dec = map(S, ('mimi_encoder', 'text_conditioner', 'flow_lm_main', 'flow_lm_flow', 'mimi_decoder')); s.tok = spm.SentencePieceProcessor(model_file=d + 'tokenizer.model'); s.bos = np.load(d + 'bos_before_voice.npy'); s.cache = {}
    def init(s, man): return {e['input_name']: np.full(e['shape'], {'nan': np.nan, 'ones': 1}.get(e.get('fill'), 0), T[e['dtype']]) for e in man}
    def run(s, ses, feed, state, man):
        names = [o.name for o in ses.get_outputs()]; r = dict(zip(names, ses.run(None, {**feed, **state})))
        return r, names[0], {e['input_name']: r[e['output_name']] for e in man}
    def voice(s, f):
        if f not in s.cache:
            x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{s.app}/assets/{f}', '-ac', '1', '-ar', '24000', '-f', 'f32le', '-'], capture_output=True).stdout, '<f4')[:240000]
            e = s.enc.run(None, {'audio': x[None, None]})[0]; e = e.reshape(1, e.shape[-2], e.shape[-1]); e = np.concatenate([s.bos.reshape(1, -1, e.shape[-1]), e], 1).astype('f4')
            s.cache[f] = s.run(s.main, {'sequence': np.zeros((1, 0, 32), 'f4'), 'text_embeddings': e}, s.init(s.b['flow_lm_state_manifest']), s.b['flow_lm_state_manifest'])[2]
        return dict(s.cache[f])
    def say(s, text, f, seed=0, temp=.7):
        rng = np.random.default_rng(seed); M = s.b['flow_lm_state_manifest']; st = s.voice(f); text = text if text[-1] in '.!?' else text + '.'
        e = s.txt.run(None, {'token_ids': np.array([s.tok.encode(text)], 'i8')})[0]; e = e.reshape(1, -1, e.shape[-1]); _, _, st = s.run(s.main, {'sequence': np.zeros((1, 0, 32), 'f4'), 'text_embeddings': e}, st, M)
        none = np.zeros((1, 0, 1024), 'f4'); cur = np.full((1, 1, 32), np.nan, 'f4'); out = []; eos = None; tail = 3 if len(text.split()) <= 4 else 1
        for i in range(160):
            r, _, st = s.run(s.main, {'sequence': cur, 'text_embeddings': none}, st, M)
            if eos is None and r['eos_logit'].ravel()[0] > -4: eos = i
            x = (rng.standard_normal((1, 32)) * temp ** .5).astype('f4'); x = x + s.flow.run(['flow_dir'], {'c': r['conditioning'], 's': np.zeros((1, 1), 'f4'), 't': np.ones((1, 1), 'f4'), 'x': x})[0]; out.append(x); cur = x[:, None]
            if eos is not None and i >= eos + tail: break
        ms = s.init(s.b['mimi_state_manifest']); L = np.stack(out, 1); au = []
        for i in range(0, L.shape[1], 12): r, n, ms = s.run(s.dec, {'latent': L[:, i:i + 12]}, ms, s.b['mimi_state_manifest']); au.append(r[n].ravel())
        return np.concatenate(au)
