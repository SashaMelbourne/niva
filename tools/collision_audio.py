"""Seeded mono metal impact and looping paint friction for the Niva."""
import wave
from pathlib import Path
import numpy as np

rng = np.random.default_rng(411)
rate = 32000
t = np.arange(rate*2)/rate


def noise(hz):
    bands = np.fft.rfftfreq(len(t), 1/rate)
    sound = np.fft.irfft(np.fft.rfft(rng.normal(size=len(t))) * np.exp(-(bands/hz)**2))
    return sound/sound.std()


def save(name, y):
    pcm = (np.clip(y/np.max(np.abs(y)), -1, 1)*28700).astype('<i2')
    with wave.open(str(Path("assets/sounds")/(name+".wav")), "wb") as stream:
        stream.setparams((1,2,rate,len(pcm),'NONE','not compressed'))
        stream.writeframes(pcm.tobytes())


hit = noise(140)*np.exp(-13*t)
for delay, gain in [(0,1),(.038,.63),(.092,.34),(.21,.17),(.38,.09)]:
    elapsed = np.maximum(0,t-delay)
    envelope = (1-np.exp(-1700*elapsed))*np.exp(-20*elapsed)
    hit += gain*(noise(580)*.62+noise(4700)*.39)*envelope
    for f in (57,106,177,408,881,1042,2391):
        hit += gain*np.sin(2*np.pi*f*(elapsed+.004*(1-np.exp(-52*elapsed))))*(
            (1-np.exp(-950*elapsed))*np.exp(-(7+f*.004)*elapsed))*(80/f)**.65
save("impact", np.tanh(.98*hit[:rate]))
friction = (.34*noise(410)+.32*noise(4600)+.16*noise(9800))
for f in (481,857,1081,2010):
    friction += .082*np.sin(2*np.pi*f*t+.22*noise(14))
save("scrape", friction*(1+.26*noise(16)+.12*noise(180)))


def tap(start, decay, hz):
    elapsed = np.maximum(0, t-start)
    return noise(hz)*(1-np.exp(-elapsed*1550))*np.exp(-elapsed*decay)


def ring(start, pitch, decay):
    elapsed = np.maximum(0, t-start)
    return np.sin(2*np.pi*pitch*elapsed)*np.exp(-elapsed*decay)


handle = tap(0,58,1510)+tap(.074,34,710)+.36*ring(.072,270,23)
hinge = np.sin(2*np.pi*(534*t-197*t**2)) * np.sin(np.pi*t*5.7)
save("open", (handle+.15*hinge*np.exp(-((t-.33)/.127)**2))[:rate])
door = tap(.015,41,680)+.93*tap(.047,17,114)+.61*tap(.066,69,2190)
door += 1.4*ring(.032,73,14)+.46*ring(.051,171,18)+.31*tap(.165,42,3142)
save("close", np.tanh(.74*door[:rate]))
step = tap(0,27,163)+.61*tap(.066,28,1180)+.26*tap(.108,23,4900)
save("step", step[:rate//3])
