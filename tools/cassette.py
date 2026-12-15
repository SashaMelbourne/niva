"""Original synth-pop and dance loops for the car deck. Run from the repository root."""
import wave
import numpy as np
from pathlib import Path

rate = 44100
rng = np.random.default_rng(413)
out = Path("assets/sounds")
tau = np.pi*2


def write(name, signal):
    with wave.open(str(out / (name+'.wav')), 'wb') as file:
        file.setparams((1 if signal.ndim == 1 else 2, 2, rate, 0, 'NONE', ''))
        sound = signal/max(0.01, np.max(np.abs(signal)))
        file.writeframes(np.int16(sound*30000).tobytes())


def tone(t, hz):
    return np.sin(tau*t*hz)


def texture(n):
    noise = rng.normal(0, .44, n)
    return noise - np.roll(noise, 1)


def foley():
    t = np.arange(int(rate*.62))/rate
    for name, notes, tail in [('chop', [116, 296, 460, 1630], 24),
                              ('hammer', [285, 673, 1182, 3304], 20),
                              ('metal', [1257, 1520, 2144, 3519], 11)]:
        hit = texture(len(t))*np.exp(-90*t)
        hit += sum(.86/(i+1)*tone(t, hz)*np.exp(-(tail+i*4)*t) for i, hz in enumerate(notes))
        if name == 'chop':
            hit += rng.normal(0, .14, len(t))*np.exp(-t*16)+tone(t, 74+60*np.exp(-25*t))*np.exp(-35*t)
        write(name, hit+.29*np.roll(hit, 2727))
    gust = np.convolve(texture(len(t)), np.hanning(12), 'same')
    write('swish', (gust+tone(t, 112+13*t)*.34)*(np.sin(t*tau/.62)**2)*np.exp(-2*t))


def track(title, bpm, shift):
    beat = 60/bpm
    size = int(beat*rate*4*32)
    mix = np.zeros((size, 2))
    def put(start, wave, pan=0):
        at = round(start*beat*rate)
        index = (np.arange(len(wave))+at) % size
        mix[index,0] += wave*(1-pan)
        mix[index,1] += wave*(1+pan)
    def note(start, length, midi, level, synth, pan=0):
        freq = 440*2**((midi+shift-69)/12)
        t = np.arange(int((beat*length+.18)*rate))/rate
        a = np.minimum(1,t/.011)*np.exp(-np.maximum(t-beat*length,0)*28)
        if synth == 'bass':
            signal = tone(t,freq)+.46*tone(t,freq*2)+.18*tone(t,freq*3)
            a *= np.exp(-3.3*t)
        elif synth == 'pad':
            a *= np.minimum(1,t/.34)*np.exp(-.4*t)
            signal = tone(t,freq*.997)+.85*tone(t,freq*1.003)+.31*tone(t,freq*2)
        elif synth == 'keys':
            signal = np.sin(t*freq*tau+1.6*tone(t,freq*2)*np.exp(-t*9))+.21*tone(t,freq*4)
            a *= np.exp(-4.2*t)
        else:
            vib = .001*tone(t,5)*np.minimum(.28,t)
            signal = sum(tone(t+vib,freq*h)/h**1.25 for h in range(1,8))
            signal += .58*tone(t,freq*1.006)
            if shift:signal += tone(t,freq/2)*.63
            a *= np.exp(-1.64*t)
            for i in [1,2]:put(start+.75*i, signal*a*level*.27**i, .52*(-1)**i)
        put(start,signal*a*level,pan)
    t = np.arange(rate//2)/rate
    kick = (np.sin(tau*(49*t+2.92*(1-np.exp(-49*t))))+.18*texture(len(t))*np.exp(-150*t))*np.exp(-10*t)
    hat = texture(len(t))*np.exp(-19*t)
    snare = (rng.normal(0,.71,len(t))+tone(t,184)*np.exp(-t*29))*np.exp(-21*t)
    chords = [(45,60,64,69),(41,60,65,69),(48,60,64,67),(43,59,62,67),
              (45,60,64,69),(41,60,65,69),(38,62,65,69),(40,59,64,68)]
    theme = [[76,76,72,74,76,79],[77,76,72,69,72,74],[76,79,79,76,74,72],[71,74,76,74,71,67],
             [69,72,76,81,79,76],[77,76,72,69,65,69],[74,77,76,74,72,69],[68,71,76,74,71,68]]
    if shift:theme = [s[2:]+s[:2] for s in theme]
    for bar in range(32):
        root,*keys = chords[bar%8]
        b = bar*4
        for i,k in enumerate(keys):
            note(b,3.8,k-12,.062,'pad',(-.34+i*.31))
            for j in [.5,1.75,2.5,3.5]:note(b+j,.28,k,.064,'keys',.23)
        for j in range(4):
            if bar not in [15,23] or j<2:
                if not shift or j%2==0:put(b+j,kick*.69)
                note(b+j+.49,.39,root,.39,'bass')
                if j%2:put(b+j,snare*.32)
                if j in [0,2]:note(b+j,.24,root-12,.26,'bass')
            put(b+j+.5,hat*.119,-.24)
            put(b+j+.254,hat*.046,.42)
        if bar%8==7:
            for i in range(4):put(b+3+.25*i,snare*.071*(i+1))
        if not 16<=bar<20:
            for j,k in enumerate(theme[bar%8]):
                offset = [0,.75,1,1.5,2.5,3.25][j]
                note(b+offset,[.63,.18,.4,.91,.62,.65][j],k-(12 if 8<=bar<16 else 0),.16,'lead',-.11)
        if bar>=8:
            for i in range(8):note(b+.5*i,.26,keys[i%3]+12,.042,'keys',.45*(-1)**i)
    write(title,np.tanh(mix*1.41))


if __name__ == '__main__':
    foley()
    track('platform', 126, 0)
    track('lights', 108, -2)
