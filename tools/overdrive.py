"""Render the wave-ten track and enemy signatures. Offline only: numpy + ffmpeg."""
import subprocess
from pathlib import Path
import numpy as np

RATE = 22050
TAU = 2*np.pi
STEP = 60/160/4
rng = np.random.default_rng(1031)


def time(seconds):
    return np.arange(round(seconds*RATE))/RATE


def mix(track, at, samples):
    ids = (round(at*RATE)+np.arange(len(samples))) % len(track)
    track[ids] += samples


def envelope(t, attack=.003, release=.018):
    return np.minimum(1, t/attack)*np.minimum(1, (t[-1]-t)/release)


def osc(hz):
    return TAU*np.cumsum(hz)/RATE


def noise(t, low, high):
    hz = np.fft.rfftfreq(len(t), 1/RATE)
    spec = np.fft.rfft(rng.normal(size=len(t)))
    wave = np.fft.irfft(spec*((hz>low)&(hz<high)),n=len(t))
    return wave/max(.01, wave.std())


def write(name, track, level):
    track = np.tanh(track)
    track *= min(.82/np.abs(track).max(), level/np.sqrt(np.mean(track**2)))
    subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(RATE),'-ac','1',
                    '-i','-','-c:a','libvorbis','-q:a','4',str(Path('sound')/(name+'.ogg'))],
                   input=(track*32000).astype('<i2').tobytes(),check=True)


def riff(key, steps):
    t = time(steps*STEP)
    f = 440*2**((key-69)/12)
    # Detuned fifths through a soft clipper, with a separate low sine.
    a = TAU*f*t
    body = sum(np.sin(a*r*h+.06*h*np.sin(3*a))/h
               for r in (1.995,2.008,2.997) for h in range(1,9))
    pick = noise(t,1000,4200)*.26*np.exp(-80*t)
    drive = np.tanh((body+pick)*(1.15+2.7*np.exp(-30*t)))
    return (.44*drive+.58*np.sin(a))*envelope(t,.002,.025)*np.exp(-.76*t/t[-1])


def lead(key, steps):
    t = time(steps*STEP)
    a = TAU*440*2**((key-69)/12)*t+.21*np.sin(TAU*5.6*t)
    tones = sum(np.sin(a*r*i)/i for r in (.994,1.006) for i in range(1,7))
    return np.tanh(1.2*tones)*envelope(t,.012,.042)*np.exp(-.6*t/t[-1])


def track():
    # Overdrive: 40 bars, 60 seconds. Each phrase has its own drum fill.
    drums = np.zeros(RATE*60)
    synth = np.zeros_like(drums)
    pump = np.ones_like(drums)
    t = time(.34)
    kick = np.sin(osc(48+165*np.exp(-34*t)+10*np.exp(-7*t)))
    kick = (1.26*np.tanh(1.9*kick)*np.exp(-8*t)
            +.4*noise(t,1000,5500)*np.exp(-160*t))*envelope(t,.001)
    t = time(.28)
    snare = (.68*np.sin(osc(173+129*np.exp(-36*t)))*np.exp(-23*t)
             +.43*noise(t,900,7800)*np.exp(-14*t))*envelope(t,.001)
    motif = [[(0,0,3),(6,1,2),(8,0,3),(12,7,2),(14,6,2)],
             [(0,0,4),(6,3,2),(8,1,3),(11,0,2),(14,-2,2)],
             [(0,0,3),(3,7,1),(6,12,4),(12,10,2),(14,7,2)],
             [(0,6,3),(4,3,3),(8,1,4),(13,-2,3)]]
    for bar in range(40):
        section, j = divmod(bar,8)
        base = bar*16*STEP
        root = [28,28,29,28,24,24,26,29][j]
        half = section==2 and j<4
        kicks = [0,3,6,10] if half else [0,4,8,12]
        if j in [1,5,7]:
            kicks += [14]
        for k in kicks:
            at = base+k*STEP
            mix(drums,at,kick)
            t = time(.16)
            mix(pump,at,-.84*np.exp(-19*t)*envelope(t,.001))
        for k in ([8] if half else [4,12]):
            mix(drums,base+k*STEP,snare)
        for k in range(0,16,1 if section==4 else 2):
            off = k%4==2
            t = time(.14 if off else .055)
            hat = (.13 if off else .071)*noise(t,5700,9700)*np.exp(-4*t/t[-1])
            mix(drums,base+k*STEP,hat*envelope(t,.001,.01))
        if j%4==0:
            t = time(.91)
            mix(drums,base,.16*noise(t,3000,9900)*np.exp(-4*t)*envelope(t))
        if j==7:
            for k in [10,11,13,14,15,15.5]:
                mix(drums,base+k*STEP,.48*snare)
            t = time(6*STEP)
            mix(drums,base+10*STEP,.15*noise(t,750,5400)*(t/t[-1])**2*envelope(t))
        accents = [0,3,6,8,10,11,14] if j%2==0 else [0,2,5,7,8,11,12,15]
        if half:
            accents = [0,3,6,10,14]
        if section in [1,3]:
            accents = [0,2,4,6,8,10,12,14]
        for k,nxt in zip(accents,accents[1:]+[16]):
            key = root+(7 if k in [5,11] else (1 if k==15 else 0))
            mix(synth,base+k*STEP,riff(key,(nxt-k)*(.96 if half else .84)))
        if section in [1,3,4] or (section==0 and j%4==3):
            for k,interval,duration in motif[j%4]:
                voice = lead(64+interval,duration)
                mix(synth,base+k*STEP,.235*voice)
                mix(synth,base+(k+3)*STEP,.069*voice)
                if section==4:
                    mix(synth,base+k*STEP,.105*lead(52+interval,duration))
        elif j%2==0:
            t = time(.48)
            stab = np.sin(osc(310*np.exp(-3*t))+3.5*np.sin(TAU*71*t))
            mix(synth,base+8*STEP,.27*stab*envelope(t)*np.exp(-3*t))
    write('overdrive',drums+synth*pump,.133)


def throat(t, pitch, vowels):
    a = osc(pitch*(1+.05*np.sin(37*t)+.013*noise(t,20,80)))
    raw = np.tanh(3*np.sin(a))+.62*np.sin(1.5*a)+.21*noise(t,120,3900)
    hz = np.fft.rfftfreq(len(t),1/RATE)
    curve = sum(np.exp(-((hz-f)/width)**2)*gain for f,width,gain in vowels)
    return np.fft.irfft(curve*np.fft.rfft(raw),n=len(t))


def calls():
    t = time(.94)
    groan = throat(t,97+27*np.sin(4*t),[(180,95,1),(560,130,1.5),(1120,160,.9)])
    write('clubgoer',groan*envelope(t,.16,.32),.076)
    t = time(.53)
    shriek = throat(t,183+173*np.sin(6*t),[(440,200,.85),(1300,220,1.3),(2650,410,1)])
    write('runner',shriek*envelope(t,.055,.21)*(.82+.18*np.sin(112*t)),.056)
    t = time(1.06)
    roar = throat(t,59+24*np.cos(t*10),[(87,48,1),(290,125,2),(740,110,1)])
    roar += .35*np.sin(osc(52+28*np.exp(-10*t)))
    write('bouncer',roar*envelope(t,.03,.3)*(.62+.38*np.cos(t*12)),.11)
    t = time(.99)
    chant = sum(np.sin(osc(f*(1+.018*np.sin(28*t)))+.8*np.sin(TAU*f*2*t))
                for f in [146.83,220.3,294.1,311.1])
    write('mage',chant*envelope(t,.27,.38)*(.55+.25*np.sin(t*18)),.065)
    clicks = np.zeros(len(time(.54)))
    for i,at in enumerate([0,.047,.1,.222,.267,.314,.39]):
        t = time(.087)
        click = np.sin(osc(630+1460*np.exp(-48*t)+120*(i%3)))+.66*noise(t,2600,6800)
        mix(clicks,at,click*np.exp(-40*t)*envelope(t,.001))
    write('spider',clicks,.047)
    t = time(.77)
    cheer = sum(np.sin(osc(f*(1+.67*np.sin(4*t)+.023*np.sin(54*t)))) for f in [346,368,524])
    write('fan',cheer*envelope(t,.07,.31)*(.58+.24*np.sin(t*19)),.059)
    t = time(1.23)
    f = 68+64*(.5+.5*np.cos(15*t))**3
    scratch = np.sin(osc(f)+2.9*np.sin(osc(f*2.04)))*(.6+.4*np.sin(24*t))
    write('dead_air',scratch*envelope(t,.04,.28),.092)


if __name__=='__main__':
    track()
    calls()
