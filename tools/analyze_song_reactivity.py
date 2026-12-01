"""Derive compact, recording-specific control curves. No audio is exported."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
RATE = 22050
DT = .25
N = 4096
FREQS = np.fft.rfftfreq(N, 1 / RATE)
PITCHES = 110 * 2 ** (np.arange(0, 36*2)/24)
WINDOW = np.hanning(N)
BINS = np.arange(len(FREQS))


def smooth(x, radius):
    return np.convolve(np.pad(x, radius, mode="edge"),
                       np.ones(2*radius+1)/(2*radius+1), mode="valid")


def normalize(x):
    lo, hi = np.percentile(x, [10, 90])
    return np.clip((x-lo)/max(hi-lo, 1e-8), 0, 1)


def analyze(samples):
    # Half-window offset makes every frame correspond to its playback time.
    padded = np.pad(samples, N//2)
    hop = round(RATE*DT)
    times = np.arange(0, len(samples), hop)
    pitch, energy, treble, bass, flux, confidence = [], [], [], [], [], []
    last = None
    for at in times:
        frame = padded[at:at+N] * WINDOW
        mag = np.abs(np.fft.rfft(frame))
        power = mag**2
        total = power.sum()+1e-12
        energy.append(np.log1p(total))
        bass.append(power[(FREQS>=25)&(FREQS<110)].sum()/total)
        treble.append(power[(FREQS>=1800)&(FREQS<6500)].sum()/total)
        shape = mag/(mag.sum()+1e-12)
        flux.append(float(np.maximum(shape-last,0).sum()) if last is not None else 0.)
        last = shape
        # Harmonic salience over the voice/lead-instrument range. A mixed
        # recording cannot identify the singer with certainty.
        whitened = np.log1p(mag/(np.mean(mag)+1e-9))
        score = np.zeros_like(PITCHES)
        for h in range(1, 7):
            score += np.interp(PITCHES*h*N/RATE, BINS, whitened)/h**.6
        best = int(np.argmax(score))
        pitch.append(np.log2(PITCHES[best]))
        confidence.append((score[best]-np.median(score))/max(score[best],1e-9))
    e = normalize(np.array(energy))
    high = smooth(normalize(np.array(treble)), 2)
    # Median filtering and smoothing prevent octave jumps/rapid terrain jitter.
    p = np.array(pitch)
    p = np.array([np.median(p[max(0,i-2):i+3]) for i in range(len(p))])
    p = smooth(normalize(p), 3)
    c = np.clip(np.array(confidence)*2,0,1) * np.clip(e*2,0,1)
    p = smooth(.5+(p-.5)*c,2)
    # Candidate thunder: unusually bass-dominant, strong spectral change
    # and sustained low-band energy. Not a semantic thunder classifier.
    b = np.array(bass)
    f = normalize(np.array(flux))
    strength = b * (.45+.55*f) * (.4+.6*e)
    threshold = max(.20,float(np.percentile(strength,97)))
    strikes = []
    for i in range(1,len(strength)-1):
        if strength[i] < threshold or strength[i] < max(strength[i-1],strength[i+1]):
            continue
        if b[i] < .35 or max(b[i-1],b[i+1]) < .22:
            continue
        t = round(times[i]/RATE,3)
        if not strikes or t-strikes[-1] >= 3.0:
            strikes.append(t)
    def quantize(v):
        return "".join(str(int(x)) for x in np.rint(np.clip(v,0,1)*9))
    return {"step":DT,"pitch":quantize(p),"energy":quantize(smooth(e,2)),
            "treble":quantize(high),"onset":quantize(f),"strikes":strikes}


def self_test():
    t = np.arange(RATE*12)/RATE
    a = np.sin(2*np.pi*220*t[:RATE*6])
    b = np.sin(2*np.pi*440*t[:RATE*6])
    r = analyze(np.concatenate((a,b)).astype(np.float32))
    assert np.mean([int(x) for x in r["pitch"][8:16]]) < np.mean([int(x) for x in r["pitch"][32:40]])
    assert len(r["pitch"]) == len(r["energy"]) == 48
    assert all(y-x >= 3 for x,y in zip(r["strikes"],r["strikes"][1:]))


def main():
    self_test()
    source = (ROOT/"scripts/song_level.gd").read_text()
    masters = dict((int(k),v) for k,v in re.findall(r'(\d+): "([a-f0-9]{64})"',source))
    by_hash = {v:k for k,v in masters.items()}
    profiles = {}
    for file in sorted((ROOT/"audio/levels").glob("*.mp3")):
        digest = hashlib.sha256(file.read_bytes()).hexdigest()
        mode = by_hash.get(digest)
        if mode is None:
            continue
        pcm = subprocess.check_output(["ffmpeg","-v","error","-i",str(file),
                                        "-ac","1","-ar",str(RATE),"-f","f32le","-"])
        samples = np.frombuffer(pcm,dtype="<f4")
        if not len(samples):
            raise ValueError(f"Empty recording: {file.name}")
        profile = analyze(samples)
        profile["duration"] = round(len(samples)/RATE,3)
        profiles[str(mode)] = profile
        print(f"mode={mode} frames={len(profile['pitch'])} bass-transient candidates={len(profile['strikes'])}")
    missing = set(masters)-{int(k) for k in profiles}
    if missing:
        raise SystemExit(f"Missing matching recordings: {sorted(missing)}")
    target = ROOT/"audio/generated/song_reactivity.json"
    target.parent.mkdir(parents=True,exist_ok=True)
    target.write_text(json.dumps(profiles,separators=(",",":"))+"\n")
    print(f"Analyzed {len(profiles)} exact masters")


if __name__ == "__main__":
    main()
