import numpy as np, wave, sys
SR=44100; BPM=100; beat=60/BPM; bars=16; L=int(SR*beat*4*bars)
out=np.zeros(L); 
def midi(n): return 440*2**((n-69)/12)
def add(sig, start):
    s=int(start*SR); e=min(L,s+len(sig)); 
    if s>=L: return
    out_part=sig[:e-s]; buf[s:e]+=out_part
    # wrap tail for seamless loop
    rest=sig[e-s:]
    if len(rest): buf[:len(rest)]+=rest
def env(n, a, d, sus=None):
    t=np.arange(n)/SR
    e=np.minimum(1,t/a) if a>0 else np.ones(n)
    return e*np.exp(-t/d)
def lp(x,cut): return x
rng=np.random.default_rng(3)
# chords (F major): Fmaj7, Dm7, Bbmaj7, C(add9)
chords=[[53,57,60,64],[50,53,57,60],[46,50,53,57],[48,52,55,62]]
roots=[41,38,46-12+12,36]
roots=[41,38,34,36]
stems={}
for name in ['pad','bass','pluck','drums','lead']:
    stems[name]=np.zeros(L)
# PAD
buf=stems['pad']
for bar in range(bars):
    ch=chords[bar%4]; dur=beat*4
    n=int(SR*(dur+1.2)); t=np.arange(n)/SR
    sig=np.zeros(n)
    for note in ch:
        f=midi(note+12)
        for det in (-0.12,0.12):
            ph=2*np.pi*f*(1+det/100)*t
            sig+= (2/np.pi)*np.arcsin(np.sin(ph))*0.5 + 0.15*np.sin(2*ph)
    e=np.minimum(1,t/0.6)*np.where(t<dur, 1, np.exp(-(t-dur)/0.4))
    add(sig*e*0.035, bar*dur)
# BASS
buf=stems['bass']
pattern=[(0,1.5),(1.5,0.5),(2,1.5),(3.5,0.5)]
for bar in range(bars):
    r=roots[bar%4]
    for (b,d) in pattern:
        n=int(SR*d*beat*0.95); t=np.arange(n)/SR; f=midi(r if b!=3.5 else r+7)
        sig=np.sin(2*np.pi*f*t)+0.25*np.sin(4*np.pi*f*t)
        e=np.minimum(1,t/0.01)*np.exp(-t/0.6)*np.minimum(1,(n/SR-t)/0.03)
        add(sig*e*0.32, bar*4*beat+b*beat)
# PLUCK arpeggio (marimba-like)
buf=stems['pluck']
arp=[0,1,2,3,2,1,2,3]
for bar in range(bars):
    ch=chords[bar%4]
    for k in range(8):
        pass
        note=ch[arp[k]]+12
        n=int(SR*0.9); t=np.arange(n)/SR; f=midi(note)
        sig=np.sin(2*np.pi*f*t)+0.35*np.sin(2*np.pi*4*f*t)*np.exp(-t/0.05)
        e=np.minimum(1,t/0.004)*np.exp(-t/0.28)
        vel=0.11 if k%2==0 else 0.075
        add(sig*e*vel, bar*4*beat+k*beat/2)
# LEAD melody bars 8-15 (bell)
buf=stems['lead']
mel=[ (0,72,1),(1,74,0.5),(1.5,76,1.5),(3,72,1), (4,77,1.5),(5.5,76,0.5),(6,74,2),
      (8,70,1),(9,72,0.5),(9.5,74,1.5),(11,77,1), (12,76,1),(13,74,1),(14,72,2)]
for rep in (8,12):
    pass
for (b,note,d) in mel:
    for base in (8*4,):
        n=int(SR*(d*beat+0.8)); t=np.arange(n)/SR; f=midi(note)
        sig=np.sin(2*np.pi*f*t)+0.2*np.sin(2*np.pi*2.01*f*t)+0.08*np.sin(2*np.pi*3*f*t)
        e=np.minimum(1,t/0.01)*np.exp(-t/0.7)
        add(sig*e*0.07, (base+b)*beat)
# DRUMS
buf=stems['drums']
for bar in range(bars):
    pass
    for b in range(4):
        st=bar*4*beat+b*beat
        if b in (0,2) or (b==3 and bar%2):
            n=int(SR*0.35); t=np.arange(n)/SR
            f=50+90*np.exp(-t/0.035); ph=2*np.pi*np.cumsum(f)/SR
            add(np.sin(ph)*np.exp(-t/0.12)*0.42, st if b!=3 else st+beat/2)
        if b in (1,3):
            n=int(SR*0.2); t=np.arange(n)/SR
            nz=rng.standard_normal(n); nz=nz-np.concatenate([[0],nz[:-1]])*0.6
            add(nz*np.exp(-t/0.045)*0.06+np.sin(2*np.pi*190*t)*np.exp(-t/0.05)*0.08, st)
        for h in (0,0.5):
            n=int(SR*0.05); t=np.arange(n)/SR
            nz=rng.standard_normal(n); nz=np.diff(np.concatenate([[0],nz]))
            add(nz*np.exp(-t/0.012)*(0.015 if h==0 else 0.025), st+h*beat)
# pluck delay (wrapping)
d=int(SR*beat*0.75); p=stems['pluck']; dl=np.zeros(L)
for k,g in ((1,0.35),(2,0.15)):
    dl+=np.roll(p,d*k)*g
stems['pluck']+=dl
mix=stems['pad']+stems['bass']+stems['pluck']+stems['drums']+stems['lead']
# soft low-pass on whole mix to keep it mellow (cheap: moving average 3)
mix=np.convolve(mix,[0.25,0.5,0.25],mode='same')
mix=np.tanh(mix*1.2)
mix=mix/np.max(np.abs(mix))*0.85
st=np.stack([mix, np.roll(mix, 220)],1)
with wave.open(sys.argv[1],'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((st*32767).astype('<i2').tobytes())
print('len', L/SR)
