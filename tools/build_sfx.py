# builds game/sfx from CC0 downloads plus synthesis.
# Input folder: $SFX_SRC (default /var/tmp/snd/). Output: game/sfx/ in this repo.
import numpy as np, subprocess, glob, os, pathlib, imageio_ffmpeg
FF=imageio_ffmpeg.get_ffmpeg_exe(); R=44100
SRC=os.environ.get('SFX_SRC', '/var/tmp/snd/')
OUT=str(pathlib.Path(__file__).resolve().parent.parent / 'game' / 'sfx') + '/'
rng=np.random.default_rng(7)
def load(p):
    raw=subprocess.run([FF,'-v','error','-i',p,'-f','f32le','-ac','1','-ar',str(R),'-'],capture_output=True,check=True).stdout
    return np.frombuffer(raw,np.float32).astype(np.float64)
def trim(a,th=0.02):
    i=np.where(np.abs(a)>th*np.abs(a).max())[0]; return a[i[0]:i[-1]+1]
def norm(a,pk=0.9): return a/max(np.abs(a).max(),1e-9)*pk
def fade(a,i=0.004,o=0.05):
    a=a.copy(); n=min(int(i*R),len(a)); m=min(int(o*R),len(a))
    if n: a[:n]*=np.linspace(0,1,n)
    if m: a[-m:]*=np.linspace(1,0,m)
    return a
def save(name,a,pk=0.9,q=4):
    a=norm(a,pk).astype(np.float32)
    subprocess.run([FF,'-v','error','-y','-f','f32le','-ac','1','-ar',str(R),'-i','-','-c:a','libvorbis','-q:a',str(q),OUT+name+'.ogg'],input=a.tobytes(),check=True)
def mix(*layers):   # (signal, gain, delay)
    n=max(len(a)+int(d*R) for a,g,d in layers); out=np.zeros(n)
    for a,g,d in layers: s=int(d*R); out[s:s+len(a)]+=norm(a,1)*g
    return out
def t(sec): return np.arange(int(sec*R))/R
def noise(sec): return rng.standard_normal(int(sec*R))
def band(a,lo,hi):
    f=np.fft.rfft(a); fr=np.fft.rfftfreq(len(a),1/R)
    m=np.clip((fr-lo*0.7)/(lo*0.3+1),0,1)*np.clip((hi*1.3-fr)/(hi*0.3+1),0,1)
    return np.fft.irfft(f*m,len(a))
def env(a,att,dec): x=np.arange(len(a))/R; return a*np.minimum(x/max(att,1e-4),1)*np.exp(-x/dec)
def pitch(a,p): return np.interp(np.arange(0,len(a)-1,p),np.arange(len(a)),a)
def echo(a,d=0.11,g=0.35,n=3): return mix(*[(a,g**i,d*i) for i in range(n+1)])
def drive(a,k=2.5): return np.tanh(norm(a,1)*k)

H=SRC+'x/hits/Horror Hit Soundpack 1/Sound/Pitches/'
def hit(kind,n): return trim(load(H+f'{kind}/{kind} {n}.wav'),0.01)
M=lambda n: trim(load(SRC+f'x/monster_sfx_pack/monster_sfx_pack/monster-{n}.wav'))
S=lambda f: trim(load(SRC+f))
girl=S('high-pitch-scream-sounds2__high_pitch_scream.mp3'); alien=S('insect-or-alien-scream__insectoralien.flac')
high=S('high-pitch-scream-sounds2__high_pitch_scream_gverb.mp3')
laugh=S('evil-laugh__laugh-evil-1_0.ogg'); cackle=S('sinister-laugh__evil_laugh3-filtered.ogg')
static=load(SRC+'static__ScatterNoise1.mp3')[R*3:R*8]

# ---------- one jumpscare sound per monster: a sting, a voice, a body hit
def scare(name,hitk,hitn,voice,vp=1.0,extra=None):
    L=[(hit(hitk,hitn)[:int(1.6*R)],0.75,0.0),(drive(pitch(voice,vp),2.2),0.8,0.04),(env(band(noise(0.5),30,140),0.002,0.12),0.7,0.0)]
    if extra is not None: L.append((extra,0.5,0.06))
    save('scare_'+name,fade(drive(mix(*L)[:int(1.7*R)],1.6),0.001,0.35),0.97)
scare('long_man','Bassy',3,M(2),0.62,pitch(high,0.55))
scare('mimic_true','Mid',7,high,0.85,pitch(girl,0.8))
scare('manager','Very Bassy',2,cackle,0.6,pitch(M(5),0.7))
scare('pump_crawler','High',4,alien,1.0,pitch(M(3),1.4))
scare('snack_biter','Mid',12,M(7),1.25,pitch(alien,1.5))
scare('static','High',11,static[:R]*1.0,1.0,pitch(girl,0.55))
scare('high_beams','Very Bassy',4,M(9),0.55,env(np.sign(np.sin(2*np.pi*370*t(1.0)))*.5+np.sign(np.sin(2*np.pi*466*t(1.0)))*.5,0.01,0.6))
scare('listener','Mid',3,girl,0.62,pitch(M(4),0.9))
scare('moth','High',17,high,1.35,env(band(noise(1.2),200,3000)*(np.sin(2*np.pi*27*t(1.2))>0),0.01,0.7))
scare('lurker','Bassy',8,high,1.0,cackle)

# ---------- monster voices
save('growl',fade(pitch(M(1),0.8),0.02,0.1),0.85); save('monster',fade(M(2),0.01,0.1),0.85); save('monster2',fade(pitch(M(6),0.85),0.01,0.1),0.85)
save('roar',fade(echo(pitch(M(5),0.7)),0.01,0.3)); save('roar2',fade(echo(pitch(M(8),0.75)),0.01,0.3))
save('scream',fade(high,0.005,0.3)); save('scream2',fade(echo(girl),0.005,0.2)); save('screech',fade(pitch(alien,1.2),0.005,0.2))
save('laugh',fade(echo(laugh,0.19,0.3),0.01,0.3)); save('cackle',fade(cackle,0.01,0.3))
save('sting',fade(hit('High',8)[:R*2],0.001,0.6),0.8); save('boom',fade(hit('Very Bassy',1)[:R*3],0.001,1.0),0.9)

# ---------- footsteps cut from real recordings
def steps(f,names):
    a=load(SRC+'x/kddDifferentSteps_0/'+f); e=np.convolve(np.abs(a),np.ones(441)/441,'same')
    on=[];i=0
    while i<len(e)-R//20:
        if e[i]>0.3*e.max(): on.append(max(i-300,0)); i+=int(0.35*R)
        else:i+=200
    on=on or [0]
    for k,n in enumerate(names):   # too few real steps: vary the pitch of the one we have
        c=a[on[k%len(on)]:on[k%len(on)]+int(0.28*R)]
        if k>=len(on): c=pitch(c,0.9)
        save(n,fade(c,0.002,0.1),0.7)
    print(f,len(on),'steps')
steps('wood02.ogg',['step1','step2']); steps('gravel.ogg',['gravel1','gravel2'])

# ---------- heartbeat, one beat (lub-dub)
def thump(f,d): x=t(0.22); return np.sin(2*np.pi*f*x*(1-x))*np.exp(-x/d)*np.minimum(x/0.006,1)
save('heart',fade(mix((thump(62,0.05),1,0),(thump(52,0.045),0.7,0.19)),0.001,0.05),0.9)

# ---------- seamless night ambience: wind, crickets, low drone
def ambience(sec=24.0):
    x=t(sec); n=len(x)
    wind=band(noise(sec),90,520)*(0.6+0.4*np.sin(2*np.pi*x*3/sec))
    gust=band(noise(sec),300,900)*np.clip(np.sin(2*np.pi*x*2/sec+1),0,1)**3
    cr=np.zeros(n)
    for f,rate,ph in ((4200,1.3,0.0),(3650,0.85,0.4)):
        k=np.arange(ph,sec-0.5,rate)
        for s in k:
            y=t(0.28); c=np.sin(2*np.pi*f*y)*(np.sin(2*np.pi*31*y)>0)*np.sin(np.pi*y/0.28)**2
            i=int(s*R); cr[i:i+len(c)]+=c
    drone=sum(np.sin(2*np.pi*round(f*sec)/sec*x)*g for f,g in ((55,1),(55.6,.8),(82.4,.4)))
    return norm(wind,1)*0.55+norm(gust,1)*0.18+norm(cr,1)*0.07+norm(drone,1)*0.16
save('ambient',ambience(),0.6)
x=t(4.0); save('hum',sum(np.sin(2*np.pi*f*x)*g for f,g in ((60,1),(120,.6),(180,.25),(240,.12)))+band(noise(4.0),1000,3000)*0.02,0.5)
# rain + thunder
rain=band(noise(8.0),900,7000); drops=np.zeros(len(rain))
for i in rng.integers(0,len(rain)-500,700): drops[i:i+400]+=np.exp(-np.arange(400)/60)*rng.uniform(-1,1)
save('rain',rain*0.5+drops*1.5,0.45)
th=band(noise(4.0),25,190)*(1+0.8*np.sin(2*np.pi*3.1*t(4.0))*np.exp(-t(4.0))); 
save('thunder',fade(mix((env(band(noise(0.4),200,2500),0.002,0.07),0.6,0),(env(th,0.08,1.2),1,0.02)),0.001,0.8))

# ---------- shop and tools
def tone(f,sec,dec,partials=((1,1),(2.01,.45),(3.0,.2),(4.2,.1))):
    x=t(sec); return sum(np.sin(2*np.pi*f*p*x)*g*np.exp(-x*p/dec*0.7) for p,g in partials)*np.minimum(x/0.003,1)
save('bell',fade(mix((tone(1318,1.4,0.6),1,0),(tone(1047,1.6,0.8),0.9,0.28)),0.001,0.2),0.75)
save('done',fade(mix((tone(784,0.6,0.25),1,0),(tone(988,0.6,0.25),1,0.09),(tone(1568,0.9,0.35),.8,0.18)),0.001,0.1),0.7)
clk=env(band(noise(0.06),1500,6000),0.001,0.008)
save('register',fade(mix((clk,1,0),(clk,.8,0.09),(tone(2093,0.9,0.35),.7,0.16),(tone(2637,0.9,0.3),.5,0.17)),0.001,0.2),0.75)
save('switch',fade(mix((clk,1,0),(env(tone(180,0.1,0.03),0.001,0.02),.5,0)),0,0.02),0.7)
save('pickup',fade(mix((env(band(noise(0.18),600,3000),0.02,0.05),.6,0),(tone(520,0.2,0.08),.35,0.02)),0.001,0.05),0.6)
save('shutter_cam',fade(S('camera__photo.ogg'),0.001,0.05),0.85)
y=t(1.3); save('flash_charge',fade(np.sin(2*np.pi*np.cumsum(900+2600*(y/1.3)**0.5)/R)*0.4*(y/1.3),0.01,0.05),0.35)
save('flare',fade(mix((env(band(noise(0.5),300,5000),0.01,0.15),1,0),(env(band(noise(2.2),1800,8000),0.2,1.5),.55,0.05),(env(tone(90,0.4,0.2),0.001,0.1),.9,0)),0.001,0.5),0.9)
save('splat',fade(mix((env(band(noise(0.35),150,1600),0.003,0.07),1,0),(env(band(noise(0.25),900,4000),0.02,0.06),.5,0.05)),0.001,0.08),0.85)
save('whoosh',fade(band(noise(0.35),250,1800)*np.sin(np.pi*t(0.35)/0.35)**2,0.01,0.05),0.6)
save('spray',fade(band(noise(0.6),1500,9000)*np.minimum(t(0.6)/0.03,1),0.01,0.2),0.6)
save('click_mouth',fade(mix(*[(env(band(noise(0.03),900,3500),0.0005,0.004),1.0-k*0.08,d) for k,d in enumerate((0,.07,.13,.18,.22,.255))]),0,0.02),0.85)
y=t(2.0); save('flutter',band(noise(2.0),150,2200)*np.clip(np.sin(2*np.pi*19*y),0,1)**2,0.7)
save('punch',fade(mix((env(band(noise(0.1),300,4000),0.001,0.02),1,0),(env(tone(150,0.2,0.06),0.001,0.04),.9,0),(tone(1760,0.8,0.3),.4,0.12)),0.001,0.1),0.85)
save('alarmstop',fade(mix((env(tone(110,0.6,0.3),0.001,0.18),1,0),(env(band(noise(1.2),200,3000),0.01,0.5),.6,0.05)),0.001,0.3),0.9)
y=t(3.0); save('tune',np.sin(2*np.pi*660*y)*0.5+np.sin(2*np.pi*663*y)*0.5,0.35)
save('static_loop',static[:R*4]*1.0,0.55)
save('static',fade(static[R:int(R*2.2)],0.01,0.3),0.8)
save('gulp',fade(mix(*[(env(np.sin(2*np.pi*np.cumsum(np.linspace(380,180,int(.12*R)))/R),0.01,0.05),1,d) for d in (0,.22,.42)]),0,0.05),0.7)
for i,(base,n) in enumerate(((150,5),(210,4),(115,6))):   # murmured "speech"
    L=[]; at=0.0
    for k in range(n):
        d=rng.uniform(.07,.15); y=t(d); f=base*rng.uniform(.85,1.25)
        v=sum(np.sin(2*np.pi*f*h*y)/h for h in range(1,14)); v=band(v,250,rng.uniform(900,2200))*np.sin(np.pi*y/d)
        L.append((v,rng.uniform(.6,1),at)); at+=d*rng.uniform(.9,1.3)
    save('human%d'%(i+1),mix(*L),0.6)
save('blip',fade(mix((tone(880,0.12,0.05),1,0),(tone(1175,0.14,0.06),.8,0.06)),0.001,0.03),0.5)
