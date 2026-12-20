"""Render original mono foley for Witcheer and Doge, using only stdlib."""
import math, random, wave, struct
from pathlib import Path
out = Path(__file__).resolve().parents[1] / 'assets' / 'match_cues'
out.mkdir(exist_ok=True)
rate=44100
def render(name, seconds, seed):
    rng=random.Random(seed); samples=[]; slow=0.; fast=0.; tau=math.tau
    for i in range(round(seconds*rate)):
        t=i/rate; u=t/seconds; n=rng.uniform(-1,1); slow+=.08*(n-slow); fast+=.54*(n-fast); band=fast-slow
        if name=='cane_throw':
            env=math.sin(math.pi*u)**1.35
            x=env*((.58+.25*math.cos(tau*(13*t+16*t*t)))*band+.09*math.sin(tau*(760*t-1300*t*t)))
        elif name=='cane_catch':
            x=(.55*band+.40*math.sin(tau*810*t)+.16*math.sin(tau*1170*t))*math.exp(-t*150)+.14*math.sin(tau*365*t)*math.exp(-t*87)
        elif name=='cane_hit':
            x=(.38*band+.42*math.sin(tau*(175*t+1.7*(1-math.exp(-40*t))))+.25*math.sin(tau*520*t)*math.exp(-48*t))*math.exp(-t*33)
        else:
            x=(.48*band*math.exp(-t*64)+.32*math.sin(tau*1330*t)*math.exp(-t*20)+.17*math.sin(tau*1976*t)*math.exp(-t*29)+.30*math.sin(tau*146*t)*math.exp(-t*43))
        samples.append(x*min(1,t/.0015,(seconds-t)/.008))
    scale=27000/max(map(abs,samples)); data=b''.join(struct.pack('<h',round(x*scale)) for x in samples)
    with wave.open(str(out/(name+'.wav')),'wb') as f:f.setparams((1,2,rate,0,'NONE','not compressed')); f.writeframes(data)
for args in [('cane_throw',.23,7),('cane_catch',.078,13),('cane_hit',.145,19),('doge_counter',.19,23)]:render(*args)
