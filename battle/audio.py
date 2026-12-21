"""Render original synth cues at import-source quality."""
import numpy as np, wave
rate=22050
def render(path,notes,step,beat=False):
    t=np.arange(round(step*rate))/rate
    parts=[]
    for i,n in enumerate(notes):
        f=440*2**((n-69)/12)
        env=np.minimum(t*200,1)*np.exp(-t*11)*np.minimum((step-t)*150,1)
        y=env*(.32*np.sin(6.283*f*t)+.15*np.sin(12.566*f*t))
        if beat:
            bass=[130.81,155.56,103.83,116.54][(i//16)%4]
            y+=.22*np.sin(6.283*bass*t)*env
            if i%4==0:y+=.28*np.sin(6.283*(110-260*t)*t)*env
            if i%2:y+=.08*np.random.default_rng(i).uniform(-1,1,len(t))*env
        parts.append(y)
    with wave.open(path+'.wav','wb') as w:
        w.setparams((1,2,rate,0,'NONE',''))
        w.writeframes((np.concatenate(parts)*32000).astype('<i2').tobytes())
render('rush',[60,67,75,67,72,67,63,70,60,67,75,67,72,79,75,70,63,70,79,75,63,70,77,75,63,70,79,75,82,79,75,70,55,62,70,74,55,62,67,70,55,62,70,74,79,74,70,67,58,65,74,70,58,65,77,74,58,65,74,70,77,74,70,65]*2,.125,True)
for key,notes in dict(start=[60,67,79],impact=[43,31],out=[65,55,48,36],win=[60,64,67,72,76,79,84,84],loss=[67,63,60,58,55,48],tie=[64,67,64,67]).items():
    render(key,notes,.052 if key in ['impact','out'] else .155)
