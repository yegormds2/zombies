"""Static Riot. 36 bars at 144 BPM with a hard loop and an eight-second dragon cue."""
import numpy as np
from overdrive import RATE, TAU, mix, time, osc, noise, envelope, write

step = 60/144/4
def bass(key, steps, acid=False):
    t = time(steps*step)
    hz = 440*2**((key-69)/12)
    a = TAU*t*hz
    mod = (2+6*np.exp(-15*t)) if acid else (.7+.6*np.sin(14*t))
    fuzz = np.tanh(2.6*(np.sin(2*a+mod*np.sin(3*a))+.42*np.sin(2.019*a)))
    return envelope(t)*(.54*fuzz+.55*np.sin(a))*np.exp(-.6*t/t[-1])

def growl():
    t = time(.88)
    a = osc(115+140*np.sin(np.pi*t/.9)**3+7*np.sin(95*t))
    return envelope(t,.08,.29)*(.47*np.sin(a+2*np.sin(1.51*a))+.2*noise(t,340,3800))

def riot():
    track = np.zeros(RATE*60)
    t = time(.31)
    kick = envelope(t,.001)*np.exp(-8*t)*(1.6*np.tanh(2*np.sin(osc(49+217*np.exp(-30*t))))
                                        +.6*noise(t,2100,5600)*np.exp(-120*t))
    t = time(.27)
    snare = envelope(t,.001)*(.9*np.sin(osc(170+132*np.exp(-35*t)))*np.exp(-18*t)
                               +.68*noise(t,570,7600)*np.exp(-13*t))
    t = time(.19)
    hat = noise(t,5300,9500)*envelope(t,.001)
    for bar in range(36):
        root = [29,29,27,30,29,32,27,28][bar%8]
        drop = 16<=bar<20
        fill = bar%8==7 or bar in [19,35]
        for i in range(16):
            at = (16*bar+i)*step + (.011 if i%2 else 0)
            if i in ([0,10] if drop else [[0,3,6,10,11],[0,2,7,9,14]][bar%2]):
                mix(track,at,kick)
            if i in [4,12] or (fill and i>12):
                mix(track,at,snare)
            elif i in [3,9,15]:
                mix(track,at,.24*snare)
            if not drop:
                mix(track,at,(.22 if i%2==0 else .11)*hat*np.exp((-14 if i%4==2 else -48)*t))
            if i in [0,3,6,10,14] and (not drop or i==0):
                offset, length = {0:(0,2.8),3:(12,1),6:(0,3),10:(7,1.7),14:(1,1.8)}[i]
                mix(track,at,.83*bass(root+offset,length,bar>=20 or i==3))
            if (8<=bar<16 or bar>=24) and i in [2,5,8,11]:
                stab = bass(53+[0,7,1,0][i//3]+(12 if bar%4==3 else 0),1.4,True)
                for j in range(3):
                    mix(track,at+j*step*3,stab*.43*(.45**j))
        if fill:
            u = time(8*step)
            mix(track,(bar*16+8)*step,envelope(u,.75)*.21*noise(u,1200,8200))
    write('static_riot',track,.21)

if __name__=='__main__':
    riot()
    write('dragon',growl(),.12)
    cue = np.zeros(RATE*8)
    for i,key in enumerate([29,36,30,41,29,30,24,29]):
        mix(cue,i*.9375,.64*bass(key,7,True))
        mix(cue,i*.9375+.234375,.29*bass(key+12,3))
    for at in [0,3.75,6.9]:
        mix(cue,at,growl())
    write('intro_dragons',cue,.17)
