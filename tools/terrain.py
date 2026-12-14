"""Generate terrain heights and road/rut/mud/water masks, all in world metres."""
import numpy as np
from pathlib import Path
import json
from numpy import sin,cos,abs,minimum,maximum,clip
def smooth(a,b,v):
    t=clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)
def avenue(z):
    return smooth(12,65,abs(z))*(6*sin(.071*z)+3*cos(.042*z))
def east(z):
    return 102+7*sin(z*.049)
def south(x):
    return 110+9*sin(.057*x)
def north(x):
    return -112-8*sin(.055*x)
def west(z):
    return -102-17*cos(.049*z)
def ford(x):
    return -38+.36*x+5*sin(x*.057)-10*smooth(0,10,x)*smooth(34,24,x)
# x,z, side facing road, facade paint, occupied, shop
lots=[]
for z,side,style in [(0,-1,0),(-24,1,1),(-53,-1,2),(-81,-1,3),(-78,1,4),(30,1,2),(57,-1,1),(87,1,3)]:
    lots.append([round(float(avenue(z)+side*13),2),z,side,style])
for z,side,style in [(28,1,3),(57,-1,4),(-67,1,5)]:
    lots.append([round(float(east(z)+side*13),2),z,side,style])
Path("assets/lots.json").write_text(json.dumps(lots))
def fields(x,z):
    x,z=np.broadcast_arrays(x,z)
    a=abs(x-avenue(z))
    b=abs(x-east(z))
    d=minimum(a,b+maximum(abs(z)-116,0))
    d=minimum(d,minimum(abs(z-south(x)),abs(z-north(x)))+maximum(abs(x)-107,0))
    d=minimum(d,abs(x-west(z))+maximum(abs(z)-115,0))
    # A farm gate on each property leads to the road
    lane=np.full_like(x,120)
    for hx,hz,side,style in lots:
        lane=minimum(lane,abs(z-hz-3.1)+maximum(abs(x-(hx-side*6))-7,0))
    farm=abs(x+46+5*sin(z*.08))+maximum(abs(z-58)-55,0)
    d=minimum(d,minimum(lane+.56,farm+.94))
    track=abs(z-ford(x))+maximum(abs(x-50)-50,0)
    mud=smooth(2,13,x)*smooth(97,82,x)*smooth(3.1,1.76,track)
    d=minimum(d,track)
    grain=(sin(x*3.2+z*2.7)+sin(z*4.4-x*1.6)+sin(x*1.1+z*.8))*.067
    noise=.45*sin(x*1.35+z*.53)+.32*sin(z*1.03-x*.73)+.21*cos(z*2.53-x*2.11)+grain
    road=smooth(2.94,1.85,d+grain+.21*noise)
    rut=maximum(smooth(.45,.08,abs(d-.81+.095*noise)),.54*smooth(.28,.03,abs(d-1.42-.18*noise)))
    mud*=.32+.68*smooth(.0,.85,.66+.43*sin(x*.25)+.24*noise)
    mud=maximum(mud,smooth(.56,1,noise)*.44*road)
    wet=smooth(.41,.82,noise+mud*.62+rut*.33)*road*smooth(.12,.65,rut+mud)
    lake=np.sqrt(((x-56)/22)**2+((z+72)/14)**2)+.07*sin(.35*z)+.045*cos(.66*x)
    water=smooth(1.02,.92,lake)
    return np.stack([road,rut,mud,wet],axis=-1),water,lake
def elevation(x,z):
    data,water,lake=fields(x,z)
    road,rut,mud,wet=data.transpose(2,0,1)
    h=.36*sin(x*.081)*cos(z*.057)+.42*sin(z*.064)+.53*cos(.042*x)-.53
    h+=smooth(118,210,maximum(abs(x),abs(z)))*(7.7+4*sin(x*.072)+3*sin(z*.067))
    h=h*smooth(0,18,np.hypot(x,z)) + (.064*sin(x*.83+z*.27)+.05*sin(z*1.22))* (1-road*.76)
    for hx,hz,side,style in lots:
        base=(.36*sin(hx*.081)*cos(hz*.057)+.42*sin(hz*.064)+.53*cos(.042*hx)-.53)*smooth(0,18,np.hypot(hx,hz))
        h+=(base-h)*smooth(11,5.7,maximum(abs(x-hx),abs(z-hz)))
    h+=.035*road-rut*(.045+mud*.135)-.067*mud
    h+=(.13-h)*smooth(1.48,1.03,lake)-water*1.42
    return h
def bake():
    span=220
    p=np.linspace(-span,span,881,dtype='f4')
    h=elevation(p[None,:],p[:,None])
    with open('assets/land.bin','wb') as f:
        f.write(h.astype('<f4').tobytes())
        # Row-major RGBA data. Byte 2 also controls the tyre model.
        p=(np.arange(2048,dtype='f4')+.5)*440/2048-span
        for offset in range(0,2048,64):
            mask,_,_=fields(p[None,:],p[offset:offset+64,None])
            f.write((mask.clip(0,1)*255).astype('u1').tobytes())
if __name__=="__main__":bake()
