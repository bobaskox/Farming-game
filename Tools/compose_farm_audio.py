"""Generate Greenhill's original audio assets (numpy, scipy, ffmpeg).
All melodies, instruments and environmental effects are synthesized here.
Runtime ships compressed files only; no synthesis on the game thread.
"""
from pathlib import Path
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "GodotProject/Audio"
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(4137)

def time(seconds):
    return np.arange(round(seconds * RATE)) / RATE

def filter_noise(n, low, high):
    return sosfiltfilt(butter(2, [low, high], btype="bandpass", fs=RATE, output="sos"), rng.normal(size=n))

def fade(x, sec=.08):
    k = min(round(sec*RATE), len(x)//2)
    s = np.sin(np.linspace(0, np.pi/2, k))**2
    x[:k] *= s
    x[-k:] *= s[::-1]
    return x

def save(name, y, target, bitrate):
    y = y / max(1e-8, np.max(np.abs(y))) * target
    channels = 1 if y.ndim == 1 else y.shape[1]
    pcm = (np.clip(y, -1, 1)*32767).astype("<i2")
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","s16le","-ar",str(RATE),"-ac",str(channels),"-i","pipe:0","-c:a","libvorbis","-b:a",bitrate,str(OUT/(name+".ogg"))], input=pcm.tobytes(), check=True)

def note(midi, seconds, instrument):
    t = time(seconds); f = 440*2**((midi-69)/12)
    if instrument == "harp":
        s = np.sin(2*np.pi*f*t)*np.exp(-2.2*t)
        s += .40*np.sin(4*np.pi*f*t+.4)*np.exp(-4.2*t)
        s += .17*np.sin(6*np.pi*f*t+.9)*np.exp(-7*t)
        s += .06*np.sin(8*np.pi*f*t)*np.exp(-11*t)
        return fade(s,.015)
    if instrument == "flute":
        p = 2*np.pi*f*t + .13*np.sin(2*np.pi*4.8*t)*(1-np.exp(-2*t))
        env = np.minimum(t/.19,1)*np.minimum((seconds-t)/.19,1)
        return (np.sin(p)+.15*np.sin(2*p)+.04*np.sin(3*p))*env
    return fade((np.sin(2*np.pi*f*t)+.18*np.sin(4*np.pi*f*t))*np.exp(-1.6*t),.06)

# A 16-measure original pastoral tune in G, 3/4, gently swung harp and flute.
BEAT=60/76
chords=[(55,59,62,67),(52,55,59,64),(48,55,60,64),(50,57,62,66),
        (55,59,62,67),(48,55,60,64),(57,60,64,69),(50,57,62,66),
        (52,55,59,64),(48,55,60,67),(55,59,62,67),(50,57,62,69),
        (48,55,60,64),(57,60,64,69),(50,57,62,66),(55,59,62,67)]
melody=[[(71,1),(69,.5),(67,1.5)],[(69,1),(67,1),(64,1)],[(67,1.5),(69,.5),(71,1)],[(69,2),(None,1)],
        [(74,1),(71,1),(69,1)],[(67,2),(64,1)],[(69,1),(72,1),(71,1)],[(69,2),(None,1)],
        [(67,1),(71,1),(76,1)],[(74,1.5),(72,.5),(67,1)],[(71,2),(69,1)],[(66,1),(69,1),(74,1)],
        [(72,1.5),(71,.5),(67,1)],[(69,1),(64,1),(67,1)],[(66,1),(69,1),(71,1)],[(67,2),(None,1)]]
n=round(16*3*BEAT*RATE)
mix=np.zeros((n,2))
def put(signal, start, gain, pan):
    idx=(round(start*RATE)+np.arange(len(signal)))%n
    for ch, level in enumerate([np.sqrt((1-pan)/2),np.sqrt((1+pan)/2)]):
        np.add.at(mix[:,ch],idx,signal*gain*level)
for bar,chord in enumerate(chords):
    start=bar*3*BEAT
    put(note(chord[0]-12,2.4,"bass"),start,.23,0)
    for i, index in enumerate([0,2,1,3,2,1]):
        put(note(chord[index]+12,1.9,"harp"),start+BEAT*(i/2 + (.045 if i%2 else 0)),.19 if i%2 else .25,-.28)
    point=start
    for pitch, beats in melody[bar]:
        if pitch is not None:
            put(note(pitch,beats*BEAT*.91,"flute"),point,.21,.23)
        point+=beats*BEAT
# Circular delay tails preserve seamless looping, with a little room width.
dry=mix.copy()
for delay, gain in [(.071,.12),(.127,.09),(.237,.06),(.401,.035)]:
    mix += np.roll(dry[:,::-1],round(delay*RATE),axis=0)*gain
save("hills_waltz",mix,.62,"56k")

# Layered quiet wind, with individually chirping woodland birds.
def wind(seconds):
    t=time(seconds)
    # filter a padded periodic copy for a natural wrap
    noise=filter_noise(len(t),110,1700)
    return noise*(.58+.21*np.sin(2*np.pi*t/seconds)+.14*np.sin(4*np.pi*t/seconds))
def chirp(length, f0, f1):
    t=time(length)
    phase=2*np.pi*(f0*t+(f1-f0)*t*t/(2*length))
    return np.sin(phase+.24*np.sin(2*phase))*np.sin(np.pi*t/length)**2
def add_at(y, signal, st, gain):
    idx=(round(st*RATE)+np.arange(len(signal)))%len(y)
    np.add.at(y,idx,signal*gain)
t=time(24)
day=wind(24)*.16
for st,f in [(1.8,2450),(5.4,3100),(9.8,2150),(16.1,2600),(20.3,3000)]:
    for j in range(3):
        add_at(day,chirp(.12,f+170*j,f-290+110*j),st+j*.19,.095)
save("meadow",fade(day,.1),.43,"32k")
night=wind(24)*.065
for st in np.arange(.4,24,1.9):
    for j in range(4):
        add_at(night,chirp(.04,3900,4000),st+j*.082,.075*(.6+.4*rng.random()))
save("night",fade(night,.1),.4,"32k")
save("winter",fade(wind(24),.1),.4,"32k")
rain=filter_noise(len(t),240,7200)*.20 + filter_noise(len(t),100,600)*.16
for st in rng.uniform(0,24,180):
    d=float(rng.uniform(.025,.075)); dt=time(d)
    add_at(rain,chirp(d, float(rng.uniform(650,2000)),320)*np.exp(-dt*20),st,.14)
save("rain",fade(rain,.1),.55,"40k")

# Short tactile feedback, rather than electronic beeps.
t=time(.46)
save("water",fade(filter_noise(len(t),420,6500)*np.sin(np.pi*t/.46)**1.4,.02),.58,"32k")
t=time(.23)
dirt=filter_noise(len(t),130,2200)*np.exp(-t*18)+.6*chirp(.23,130,48)*np.exp(-t*18)
save("soil",fade(dirt,.012),.60,"32k")
t=time(.33)
rustle=filter_noise(len(t),760,7300)*np.sin(np.pi*t/.33)**2
save("harvest",fade(rustle,.014),.58,"32k")
t=time(.2)
wood=chirp(.2,310,95)*np.exp(-t*28)+.27*filter_noise(len(t),390,3900)*np.exp(-t*30)
save("wood",fade(wood,.008),.6,"32k")
stone=chirp(.2,1650,1140)*np.exp(-t*27)+.35*filter_noise(len(t),850,6000)*np.exp(-t*50)
save("stone",fade(stone,.008),.55,"32k")
t=time(.6); heart=np.zeros_like(t)
for pitch,st in [(79,0),(83,.12),(86,.24)]:
    add_at(heart,note(pitch,.29,"harp"),st,.2)
save("care",fade(heart,.014),.5,"32k")
