"""Original music, synthesized phone and two offline voices for wave 15."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import numpy as np
from overdrive import RATE, TAU, mix, time, osc, noise, envelope, write

def synth(midi, length, attack=.012):
    t = time(length)
    a = TAU*t*440*2**((midi-69)/12)
    return (np.sin(a)+.24*np.sin(2.003*a)+.08*np.sin(4*a))*envelope(t,attack,.19)*np.exp(-1.9*t/length)

def score():
    peace = np.zeros(24*RATE)
    for bar, chord in enumerate([(45,52,56,61),(42,49,52,57),(38,45,52,54),(40,47,50,56)]*2):
        for key in chord:
            mix(peace,bar*3,.26*synth(key,4,.42))
        for i,k in enumerate([2,3,1,2,0,1,3,2]):
            mix(peace,bar*3+i*.375,.18*synth(chord[k]+12,1.86))
        mix(peace,bar*3+.77,.11*synth(chord[3]+19,2.4))
    write('day_off',peace,.16)
    alert = np.zeros_like(peace)
    for beat in range(48):
        root = [26,26,27,25,26,31][beat//8]
        t = time(.44)
        kick = np.sin(osc(47+146*np.exp(-t*22)))*np.exp(-9*t)
        mix(alert,beat*.5,kick*.92*envelope(t))
        if beat%2:
            mix(alert,beat*.5,.54*noise(t,550,6500)*envelope(t)*np.exp(-t*17))
        for j in [0,1,3]:
            p = synth(root+(12 if j==1 else 0),.20)
            mix(alert,beat*.5+j*.125,.37*np.tanh(2.5*p))
        if beat%4==0:
            for k in [12,18,25]:
                mix(alert,beat*.5,.21*synth(root+k,2.72,.22))
        if beat%8>=5:
            mix(alert,beat*.5+.25,.17*synth(root+36+beat%2,1.3))
    write('red_alert',alert,.18)
    cue = np.zeros(RATE*8)
    for i in range(32):
        mix(cue,i*.25,.22*synth([50,62,51,57,50,43,48,49][i%8],.66))
    mix(cue,0,.6*synth(26,8,.6))
    t = time(4)
    mix(cue,4,noise(t,2050,3750)*.14*envelope(t,3.9,.4))
    write('intro_matrix',cue,.17)
    bell = np.zeros(3*RATE)
    t = time(.78)
    for start in [0,1.03]:
        mix(bell,start,(np.sin(440*TAU*t)+np.sin(480*TAU*t))*.32*envelope(t,.02,.04))
    write('phone_ring',bell,.22)
    for name,voice,text in [
        ('offer','rms','Make a choice. Blue one, or red one?'),
        ('escape','slt','Time to escape the matrix. You won this battle.')]:
        with TemporaryDirectory() as folder:
            wav = Path(folder)/'speech.wav'
            subprocess.run(['flite','-voice',voice,'-t',text,'-o',wav],check=True)
            tone = 'highpass=f=330,lowpass=f=3200' if name=='escape' else 'highpass=f=100,aecho=0.9:0.7:80:0.18'
            subprocess.run(['ffmpeg','-y','-v','error','-i',wav,'-af',tone+',loudnorm=I=-14:TP=-1.8:LRA=6',
                            '-ar','22050','-c:a','libvorbis','-q:a','5','sound/'+name+'.ogg'],check=True)

if __name__=='__main__':
    score()
