"""Offline synthesis at 22.05 kHz. Only the Ogg files ship."""
import numpy as np, subprocess
rng=np.random.default_rng(86)
rate=22050
tau=2*np.pi
def start(length):
    global out
    out=np.zeros(round(rate*length))
def add(at,duration,hz,vol,decay=3,shape='sin',bend=0,attack=.003):
    n=round(duration*rate)
    t=np.arange(n)/rate
    phase=hz*t+bend*.055*(1-np.exp(-t/.055))
    if shape=='noise': wave=rng.normal(0,.45,n)
    elif shape=='tri': wave=abs(phase%1-.5)*4-1
    elif shape=='saw': wave=(phase%1-.5)*1.6
    else: wave=np.sin(tau*phase)
    env=np.minimum(1,t/attack)*np.minimum(1,(duration-t)/.025)*np.exp(-decay*t/duration)
    i=round(at*rate)
    out[np.arange(i,i+n)%len(out)]+=vol*env*wave
def write(name,gain=.82):
    audio=(np.tanh(out)*gain*32000).astype('<i2')
    subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(rate),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3','sound/'+name+'.ogg'],input=audio.tobytes(),check=True)
def note(n):return 440*2**((n-69)/12)
beat=.55
start(64*beat)
for i in range(64):
    t=i*beat
    base=[38,34,41,36,38,34,36,33][i//8]
    chord=[0,3 if base in (38,33) else 4,7,14]
    if i%4==0:
        for n in chord:
            for cents in [.997,1.003]: add(t,beat*4.6,note(base+12+n)*cents,.092,.87,'saw',attack=.34)
    add(t,.4,49,.79,5,bend=122)
    add(t,.025,0,.2,4,'noise')
    for j in range(2):
        add(t+j*beat/2,.26,note(base-12+(12 if (i+j)%4==0 else 0)),.38,2,'tri')
        add(t+j*beat/2,.06 if j==0 else .15,0,.102,4,'noise')
    if i%2:
        add(t,.29,173,.28,6,bend=144)
        add(t,.4,0,.41,5,'noise')
    for j in range(4):
        index=[0,2,1,2,3,2,1,2][i%2*4+j]
        add(t+j*beat/4,.33,note(base+24+chord[index]),.118,3,'tri',attack=.008)
    lead=[69,72,74,76,77,76,74,72,69,65,69,72,74,72,69,64]
    if i>=16 and i%4!=3:
        for echo,g in [(0,.17),(.4125,.06),(.825,.03)]:
            for f in [1,1.005]:
                add(t+echo,.65,note(lead[i%16]+(12 if i>=48 else 0))*f,g,2.6,'tri',attack=.034)
write('afterglow')
start(6)
for f in [49,73.5,98,148]: add(0,6,f,.11,0,attack=.2)
add(0,6,0,.03,0,'noise')
write('hum')
for k,(hz,dur) in enumerate([(112,.34),(52,.69),(154,.19),(77,.41)]):
    start(dur)
    add(0,dur,hz,.87,6,bend=225)
    add(0,dur*.8,0,1.5,6,'noise')
    add(.012,dur*.63,hz*2,.36,6,'saw',315)
    add(.04,dur*.86,0,.47,4,'noise')
    if k==1: add(.37,.18,256,.34,4,'tri',340)
    write(str(k))
for name,voices in {
    '4':[(0,.26,110,.45,'tri',850),(.04,.17,0,.55,'noise',0)],
    'load':[(0,.13,180,.44,'tri',440),(.16,.12,0,.43,'noise',0),(.36,.09,460,.37,'saw',-180)],
    'step':[(0,.17,74,.43,'sin',50),(0,.13,0,.18,'noise',0)],
    'growl':[(0,.95,hz,.18,'saw',-33) for hz in [75,78,82,112,149]],
    'pain':[(0,.41,70,.65,'tri',300),(0,.43,0,.53,'noise',0)],
    'click':[(0,.08,470,.4,'tri',450),(0,.06,0,.42,'noise',0)],
    'buy':[(i*.08,.29,note(n),.45,'tri',0) for i,n in enumerate([65,69,76])],
    'kill':[(0,.23,128,.32,'tri',490),(.01,.17,0,.4,'noise',0)]
}.items():
    start(max(v[0]+v[1] for v in voices)+.01)
    for at,dur,hz,vol,shape,bend in voices:add(at,dur,hz,vol,4,shape,bend,.07 if name=='growl' else .002)
    write(name)
start(.64)
add(0,.64,400,.23,1.7,'tri',-290,.14)
add(0,.64,0,.22,1,'noise',attack=.19)
write('hex')
start(.42)
add(0,.42,66,.7,4,'tri',270)
add(0,.38,0,.72,5,'noise')
write('flare')
start(.31)
for at in [0,.065,.13]:
    add(at,.13,450,.22,4,'tri',790)
    add(at,.1,0,.24,3,'noise')
write('bite')

# Midnight Run. Six eight-bar phrases in F# minor, 128 BPM. Write across
# the loop boundary so the last phrase's delays ring into the downbeat.
rng = np.random.default_rng(1986)
beat = 60/128
step = beat/4
start(48*16*step)

def synth(at, steps, key, gain, voice):
    length = steps*step
    t = np.arange(round(length*rate))/rate
    phase = tau*note(key)*t
    u = t/length
    if voice == 'bass':
        wave = (np.sin(phase)+.44*np.sin(2*phase+.9*np.sin(phase)*np.exp(-17*t))
                +.18*np.sin(3*phase)+.10*np.sin(5*phase))
        env = np.exp(-1.3*u)*np.minimum(1,t/.004)
    elif voice == 'bell':
        wave = np.sin(phase+1.8*np.sin(phase*2.003)*np.exp(-13*t))
        env = np.exp(-5*u)*np.minimum(1,t/.008)
    elif voice == 'pad':
        wave = sum(np.sin(phase*f*h)/(h**1.3)
                   for f in [.996,1.004] for h in range(1,6))*.5
        env = np.sin(np.pi*u)**1.25
    else:
        vibrato = .12*np.sin(tau*5*t)*np.minimum(1,t*4)
        wave = sum(np.sin(phase*f*h+vibrato*h)/(h**1.15)
                   for f in [.998,1.002] for h in [1,2,3,5])*.5
        env = np.minimum(1,t/.024)*np.exp(-1.6*u)
    env *= np.minimum(1,(length-t)/.032)
    idx = (round(at*rate)+np.arange(len(t)))%len(out)
    out[idx] += gain*wave*env

roots = [30,30,26,28,30,33,26,25]
# Scale degrees above each bass root, keeping the upper voices close.
harmony = {30:[24,27,31,38],26:[28,31,35,38],28:[26,31,32,36],
           33:[24,28,31,35],25:[28,31,34,36]}
hook = [
    [(0,73,5),(6,76,2),(9,73,3),(12,69,4)],
    [(2,68,3),(6,69,3),(10,66,6)],
    [(0,69,5),(7,73,2),(10,76,5)],
    [(0,71,6),(8,68,3),(12,64,3)],
    [(0,66,4),(6,69,3),(10,73,6)],
    [(0,76,5),(6,73,4),(12,71,4)],
    [(0,69,7),(9,66,5)],
    [(0,65,5),(6,68,4),(12,73,3)]
]
for bar in range(48):
    section, i = divmod(bar,8)
    base = bar*16*step
    root = roots[i]
    chord = harmony[root]
    # The bridge strips the groove back to a half-time pulse.
    bridge = section==3
    for interval in chord:
        synth(base-2*step,22,root+interval,.052 if bridge else .036,'pad')
    pulse = [0,3,6,8,11,14] if section in (0,2,5) else [0,2,4,6,7,8,10,12,14]
    if bridge: pulse = [0,6,10]
    for j in pulse:
        up = 12 if j in (3,7,11) or (j==14 and i%2) else 0
        synth(base+j*step,4 if bridge else (2.4 if j%4==0 else 1.7),
              root+up,.34 if not up else .21,'bass')
    arp = [0,2,1,2,3,2,1,2] if i%2==0 else [0,1,2,3,2,1,3,2]
    for j,degree in enumerate(arp):
        if j%2==0 and (section==0 or bridge): continue
        pitch = root+chord[degree]+(12 if section in (2,3) else 0)
        for echo,level in [(0,.113),(3,.042)]:
            synth(base+(2*j+echo)*step,3.6,pitch,level,'bell')
    if section in (1,4,5) or (section==2 and i>=4):
        for j,pitch,duration in hook[i]:
            pitch -= 12 if section==2 else 0
            for echo,level in [(0,.149),(3,.044),(6,.019)]:
                synth(base+(j+echo)*step,duration,pitch,level,'lead')
    kicks = [0,8] if bridge else [0,4,8,12]
    if i in (3,7) and not bridge: kicks += [14]
    if i==7 and section in (2,5): kicks = [0,4,8]
    for j in kicks:
        at = base+j*step
        add(at,.34,51,.75,5,bend=131,attack=.001)
        add(at,.028,0,.25,5,'noise',attack=.001)
    for j in ([8] if bridge else [4,12]):
        at = base+j*step
        add(at,.23,182,.31,5,bend=90)
        for delay in [0,.012,.025]:
            add(at+delay,.063,0,.24,3,'noise')
        add(at+.023,.29,0,.27,4,'noise')
    for j in range(0,16,4 if bridge else 2):
        at = base+j*step
        add(at,.052 if j%4==0 else .135,0,.078 if j%4==0 else .116,4,'noise')
        add(at,.065,6250,.026,4,'sin')
    if i==7:
        for j in [10,12,13,15]:
            add(base+j*step,.2,132-(j-10)*9,.29,4,'sin',90)
        add(base+12*step,4*step,0,.18,0,'noise',attack=4*step)
write('midnight_run',.78)


# Wave cues share Midnight Run's key. The falling chimes leave room for
# the final hit. A rising synth answers them on the next downbeat.
start(1.58)
add(0,.48,57,.40,5,'sin',143)
for i,key in enumerate([85,81,76,73,66]):
    at=.10+i*.144
    add(at,.78,note(key),.34,4.6,'tri',attack=.009)
    add(at,.52,note(key)*2.005,.105,6,attack=.005)
    add(at+.176,.68,note(key),.085,4.8,attack=.018)
add(.68,.85,note(42),.24,3.8,'sin',attack=.04)
write('wave_clear')
start(1.20)
for i,key in enumerate([42,49,54,61]):
    at=i*.1171875
    add(at,.46,note(key),.38,3.7,'tri',-26)
    add(at,.32,note(key)*2.003,.13,4,'saw',-12)
add(.469,.69,note(66),.36,3.8,'tri',-28)
add(.469,.61,note(54),.24,4.2,'saw')
add(.469,.48,49,.61,5,bend=145)
write('wave')

# Two short pickup tones with a percussive attack.
rng=np.random.default_rng(22)
start(.29)
add(0,.047,0,.33,5,'noise')
add(0,.118,note(74),.41,3,'tri')
add(.067,.21,note(81),.35,4,'tri')
write('supply')

# Short, wordless stingers for the alternate stage.
start(.72)
for i,n in enumerate((76,83,88)):
    add(.095*i,.5,note(n),.37,4,'tri',bend=39)
    add(.095*i,.43,note(n-12),.24,5)
write('note')
start(.48)
for i in range(3):
    add(i*.124,.22,105+i*20,.33,3,'saw',bend=460)
    add(i*.124,.17,0,.23,4,'noise')
write('vinyl')
start(.22)
add(0,.19,270,.6,4,bend=840)
add(.013,.1,0,.24,4,'noise')
write('pop')
start(1.45)
for i in range(13):
    add(.055*i,.72,note(35+3*i),.19,2,'tri',bend=-60)
add(.64,.8,47,.86,3,bend=310)
write('warp')

# Half-time intermission loop in the same key and tempo as Midnight Run.
rng = np.random.default_rng(24)
beat = 60/128
start(16*beat)
for bar, root in enumerate([42,38,45,40]):
    at = bar*4*beat
    third = 3 if root==42 else 4
    for interval in [0,third,7,14]:
        add(at,4.3*beat,note(root+12+interval),.13,1,'tri',attack=.19)
    for off, interval in [(0,0),(1.5,7),(2.5,0),(3.5,12)]:
        add(at+off*beat,.68*beat,note(root+interval-12),.45,1.6,'tri',attack=.012)
    for off, interval in [(0.75,14),(1.75,7),(2.75,12)]:
        add(at+off*beat,.73*beat,note(root+24+interval),.115,2.3,'tri',attack=.015)
        add(at+(off+.75)*beat,.71*beat,note(root+24+interval),.042,3)
    for off in [0,2.5]:
        add(at+off*beat,.31,49,.58,5,bend=110)
    add(at+2*beat,.22,147,.15,5,bend=40)
    add(at+2*beat,.20,0,.27,5,'noise')
    for j in range(8):
        add(at+j*beat/2,.09 if j%2 else .046,0,.09,4,'noise')
write('wave_break')

# Spider skitter, an ominous bell chord, and a scratch into the boss downbeat.
start(2.2)
for at, key in [(0,78),(.09,85),(.21,79),(.35,90),(.54,85),(.78,78),(1.04,73)]:
    add(at,.15,note(key),.33,4,'tri',bend=85)
    add(at,.085,0,.26,4,'noise')
    add(at+.23,.22,note(key),.11,4,'tri')
add(.62,1.35,note(42),.46,2.7,'saw',bend=-25,attack=.045)
write('intro_spiders')

start(2.85)
for at, key in [(0,73),(.30,76),(.60,78),(.90,81),(1.20,85)]:
    add(at,.96,note(key),.29,2.5,'tri',attack=.035)
    add(at,.65,note(key)*2.005,.15,3)
    add(at+.25,.92,note(key),.105,3,attack=.02)
for key in [42,49,57,61]:
    add(.18,2.45,note(key),.15,.7,'tri',attack=.3)
write('intro_mages')

start(2.8)
for at, bend in [(0,630),(.18,-320),(.37,810)]:
    add(at,.19,310,.40,2,'saw',bend)
    add(at,.18,0,.24,4,'noise')
for at, key in [(.59,42),(.83,42),(1.12,45),(1.53,49)]:
    add(at,.42,49,.63,4,bend=126)
    add(at,.58,note(key),.39,2,'saw')
    add(at,.56,note(key+12),.19,3,'tri')
add(1.53,1.12,0,.19,4,'noise')
write('intro_boss')

# Uneven twin-cylinder exhaust pulses. The bike raises playback pitch with speed.
start(2.0)
rng = np.random.default_rng(45)
for cycle in range(36):
    for offset, gain in [(0, 0.78), (0.42, 0.65)]:
        at = (cycle+offset)/18
        add(at, .085, 62, gain, 4, bend=44, attack=.001)
        add(at, .051, 129, gain*.32, 4, 'tri', 41)
        add(at, .035, 0, .25, 4, 'noise')
write('cruiser', .68)
