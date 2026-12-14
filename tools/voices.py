"""Short mono calls for the village. Synthesised, no external recordings."""
from pathlib import Path
import wave
import numpy as np

rng=np.random.default_rng(9071)
rate=24000

def syllable(duration, pitch, formants, breath, tremolo, depth, roughness):
    t=np.arange(round(duration*rate))/rate
    u=t/duration
    pulse=np.sin(np.pi*2*t*tremolo+np.sin(t*7.7)*.4)
    freq=np.interp(u,np.linspace(0,1,len(pitch)),pitch)*(1.+pulse*depth*.22+.012*np.sin(29.*t))
    phase=np.cumsum(freq*(1.+roughness*rng.normal(size=len(t))))/rate
    x=np.zeros_like(t)
    for k in range(1,36):
        f=freq*k
        strength=.48/(k**1.18)
        for start,end,width,amp in formants:
            center=start+(end-start)*u
            strength+=amp*np.exp(-((f-center)/width)**2)/np.sqrt(k)
        x+=np.sin(2*np.pi*k*phase+.3*np.sin(k)) * strength * np.clip(1.-(f-7100)/2100.,0.,1.)
    x+=np.sin(phase*np.pi)*roughness*2.7
    white=rng.normal(size=len(t))
    bands=np.fft.rfftfreq(len(t),1/rate)
    filtered=np.fft.irfft(np.fft.rfft(white)*np.exp(-((bands-1080)/1300)**2),n=len(t))
    x+=filtered*breath
    amp=np.interp(u,[0.,.04,.18,.51,.75,.9,1.],[0.,.33,1.,.98,.83,.4,0.])
    amp*=1.+pulse*depth
    return np.tanh(x*.88)*amp

def sample(name, call, repeat=0.):
    if repeat:
        call=np.concatenate((call,np.zeros(int(rate*repeat)),.69*call[::1]))
    data=(np.clip(call/np.max(np.abs(call)),-1.,1.)*29500).astype('<i2')
    with wave.open(str(Path("assets/sounds")/(name+".wav")),"wb") as stream:
        stream.setnchannels(1)
        stream.setframerate(rate)
        stream.setsampwidth(2)
        stream.writeframes(data.tobytes())

sample("cow",syllable(2.24,[84,106,132,142,143,138,129,111,85],
       [(220,255,109,1.4),(589,495,98,.86),(1020,923,110,.48),(1690,1540,170,.28)],.073,6.,.058,.064))
sample("goat",syllable(.91,[334,429,431,434,381,315],
       [(747,635,156,1.36),(1319,1194,167,1.15),(2040,1740,254,.78)],.29,11.1,.38,.093))
sample("dog",syllable(.297,[204,356,402,280,214,178,121,94],
       [(575,413,159,1.8),(1337,754,219,1.52),(1632,1344,314,.79)],1.22,18.,.18,.25),.184)
sample("cat",syllable(.68,[376,537,644,572,505,379,328],
       [(1050,756,220,.71),(1920,1210,213,1.8),(2480,1985,310,.79)],.085,6.7,.057,.044))
sample("goose",syllable(.385,[291,435,477,489,494,443,354,265],
       [(930,680,138,1.68),(1390,1232,161,1.3),(2397,1783,278,1.)],.34,15.2,.12,.148),.098)
