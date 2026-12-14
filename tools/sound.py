"""Deterministic looping mono sound design for the prototype. Needs NumPy."""
import numpy as np
from pathlib import Path
import wave
rng=np.random.default_rng(2160)
rate=24000
def seconds(length):
    return np.arange(int(rate*length))/rate
def noise(t,f0,f1):
    hz=np.fft.rfftfreq(len(t),1/rate)
    n=np.fft.rfft(rng.normal(size=len(t)))
    result=np.fft.irfft(n*(1-np.exp(-(hz/f0)**4))*np.exp(-(hz/f1)**2),n=len(t))
    return result/np.std(result)
def play(name,waveform):
    power=np.quantile(np.abs(waveform),.998)
    data=(np.tanh(.94*waveform/max(power,.001))*32000).astype('<i2')
    with wave.open(str(Path('assets/sounds')/(name+'.wav')),'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(rate)
        f.writeframes(data.tobytes())
def hz(x):return np.sin(np.pi*2*x)
t=seconds(4)
phase=t*40+.042*hz(2*t)+.06*hz(3.75*t)+.026*hz(t*.75)
combustion=.95*hz(phase)+1.2*hz(phase*2+.06)+.32*hz(phase*3+.4)+.37*hz(phase*4+.16)+.16*hz(phase*7)
cycle=.72+.18*hz(phase/4)+.073*hz(phase/2)+.08*hz(phase)
motor=combustion*cycle+.24*noise(t,42,195)+.23*noise(t,190,1440)*(.23+.6*np.maximum(hz(phase),0)**3)
play("motor",motor)
play("wheels",noise(t,92,481)+.46*noise(t,545,3710)*(.4+.3*hz(2.5*t)+.16*hz(15*t)))
play("clay",noise(t,64,395)*(.45+.27*hz(4.5*t)+.16*hz(2.5*t))+.39*noise(t,604,2780)*(np.maximum(hz(t*13.25),0)**6))
t=seconds(16)
play("wind",(.54+.17*hz(t/8)+.11*hz(t/4)+.14*hz(t*5/16))*(noise(t,85,512)+.29*noise(t,608,3253))+.09*hz(t*561+.4*hz(t*.5)))
t=seconds(1.7)
r=np.zeros_like(t)
for start in [.02,.91]:
    dt=t-start
    env=np.where((dt>0)&(dt<.54),np.sin(dt/.54*np.pi)**2,0)
    pitch=dt*490+16*hz(dt*.86)+.36*hz(dt*21)
    r+=(hz(pitch)+.67*hz(pitch*2)+.18*hz(pitch*3)+.27*noise(t,618,2074))*env
play("crow",r)
x=np.maximum(t-.073,0)
pitch=532*x-606*x*x
play("yard",(hz(pitch)+.68*hz(.5*pitch)+.45*noise(t,132,1473))*np.exp(-14*x)*np.minimum(1,x*42))
t=seconds(.33)
play("spring",(hz(314*t+9*hz(2*t))+.74*noise(t,250,1510)+.33*hz(t*771))*np.sin(t*np.pi/.33)**2)
