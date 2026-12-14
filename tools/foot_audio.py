"""Original short foley for the shallow puddles and a loopable, breathing purr."""
import wave
import numpy as np

rng = np.random.default_rng(9076)
rate = 24000

def save(name, y):
    with wave.open("assets/sounds/"+name+".wav", "wb") as file:
        file.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        file.writeframes((y/np.max(np.abs(y))*27500).astype("<i2").tobytes())

def noise(t, center, width):
    hz = np.fft.rfftfreq(len(t), 1/rate)
    fft = np.fft.rfft(rng.normal(size=len(t)))
    return np.fft.irfft(fft*np.exp(-((hz-center)/width)**2), n=len(t))

t = np.arange(round(.47*rate))/rate
splash = noise(t, 125, 97)*3*np.exp(-t*24)
splash += noise(t, 1980, 1640)*.26*np.exp(-t*10)
for _ in range(104):
    u = np.maximum(0, t-rng.uniform(0., .24)**1.5*1.92)
    f = rng.uniform(340., 2880.)
    splash += .056*np.sin(2*np.pi*f*u*(1+3.*u))*np.exp(-u*(45+f*.102))
save("splash", splash*np.minimum(1, t*250)*np.minimum(1, (.47-t)*18))

t = np.arange(6*rate)/rate
breath = np.sin(np.pi*t)
phase = 2*np.pi*25*t + 1.5*breath + .6*np.sin(4*np.pi*t) + .18*np.sin(11*np.pi*t)
pulse = (.5+.5*np.cos(phase))**3
purr = sum(np.sin(h*phase+.3*h)*np.exp(-((h-4)/3)**2) for h in range(1, 12))
purr += noise(t, 208, 155)*pulse*4 + noise(t, 500, 300)*.23
save("purr", purr*(.22+.78*np.abs(breath)**.67)*(.85+.15*breath))
