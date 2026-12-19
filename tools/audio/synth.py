import numpy as np, wave, sys
SR=44100
def midi(n): return 440*2**((n-69)/12)
class Track:
    def __init__(s, bpm, bars):
        s.beat=60/bpm; s.L=int(SR*s.beat*4*bars); s.buf=np.zeros(s.L)
    def add(s, sig, start):
        st=int(start*SR)%s.L; e=min(s.L,st+len(sig)); s.buf[st:e]+=sig[:e-st]
        rest=sig[e-st:]
        while len(rest):
            n=min(len(rest),s.L); s.buf[:n]+=rest[:n]; rest=rest[n:]
def save(x, path, stereo_delay=220):
    x=np.convolve(x,[0.25,0.5,0.25],mode='same'); x=np.tanh(x*1.2); x=x/np.max(np.abs(x))*0.85
    st=np.stack([x,np.roll(x,stereo_delay)],1)
    with wave.open(path,'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((st*32767).astype('<i2').tobytes())
rng=np.random.default_rng(5)
def kick(t0, T, g=0.42):
    n=int(SR*0.35); t=np.arange(n)/SR; f=50+90*np.exp(-t/0.035); T.add(np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/0.12)*g, t0)
def snare(t0,T,g=1):
    n=int(SR*0.2); t=np.arange(n)/SR; nz=rng.standard_normal(n); nz=nz-np.concatenate([[0],nz[:-1]])*0.6
    T.add((nz*np.exp(-t/0.05)*0.07+np.sin(2*np.pi*190*t)*np.exp(-t/0.05)*0.08)*g, t0)
def hat(t0,T,g=0.02):
    n=int(SR*0.05); t=np.arange(n)/SR; nz=np.diff(np.concatenate([[0],rng.standard_normal(n)])); T.add(nz*np.exp(-t/0.012)*g, t0)
def tom(t0,T,note,g=0.3):
    n=int(SR*0.4); t=np.arange(n)/SR; f=midi(note)*(1+0.5*np.exp(-t/0.03)); T.add(np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/0.15)*g, t0)
def pad(t0,T,notes,dur,g=0.035,bright=0.15):
    n=int(SR*(dur+1.0)); t=np.arange(n)/SR; sig=np.zeros(n)
    for note in notes:
        f=midi(note)
        for det in (-0.12,0.12):
            ph=2*np.pi*f*(1+det/100)*t; sig+=(2/np.pi)*np.arcsin(np.sin(ph))*0.5+bright*np.sin(2*ph)
    e=np.minimum(1,t/0.5)*np.where(t<dur,1,np.exp(-(t-dur)/0.4)); T.add(sig*e*g,t0)
def pluck(t0,T,note,g=0.1,dec=0.28):
    n=int(SR*0.9); t=np.arange(n)/SR; f=midi(note)
    sig=np.sin(2*np.pi*f*t)+0.35*np.sin(2*np.pi*4*f*t)*np.exp(-t/0.05); T.add(sig*np.minimum(1,t/0.004)*np.exp(-t/dec)*g,t0)
def bass(t0,T,note,d,g=0.32,saw=0.0):
    n=int(SR*d*0.95); t=np.arange(n)/SR; f=midi(note)
    sig=np.sin(2*np.pi*f*t)+0.25*np.sin(4*np.pi*f*t)+saw*(2*((f*t)%1)-1)
    T.add(sig*np.minimum(1,t/0.01)*np.exp(-t/0.6)*np.minimum(1,(n/SR-t)/0.03)*g,t0)
def bell(t0,T,note,d,g=0.07):
    n=int(SR*(d+0.8)); t=np.arange(n)/SR; f=midi(note)
    T.add((np.sin(2*np.pi*f*t)+0.2*np.sin(2*np.pi*2.01*f*t)+0.08*np.sin(2*np.pi*3*f*t))*np.minimum(1,t/0.01)*np.exp(-t/0.7)*g,t0)

which=sys.argv[1]; out=sys.argv[2]
if which=='game':
    # Spiel: freundlich, etwas wacher als das Menü, 108 BPM, C-Dur: C - Am - F - G
    T=Track(108,16); b=T.beat
    ch=[[48,52,55,59],[45,48,52,55],[41,45,48,52],[43,47,50,53]]; roots=[36,33,29,31]
    for bar in range(16):
        c=ch[bar%4]; t0=bar*4*b
        pad(t0,T,[n+12 for n in c],4*b,g=0.028)
        for (x,d) in [(0,1),(1.5,.5),(2,1),(3,.5),(3.5,.5)]: bass(t0+x*b,T,roots[bar%4]+(12 if x==3.5 else 0),d)
        arp=[0,2,1,3,2,1,3,2]
        for k in range(8): pluck(t0+k*b/2,T,c[arp[k]]+24,g=0.09 if k%2==0 else 0.06,dec=0.2)
        kick(t0,T); kick(t0+2*b,T); kick(t0+2.5*b,T,0.25); snare(t0+b,T,0.8); snare(t0+3*b,T,0.8)
        for k in range(8): hat(t0+k*b/2,T,0.012 if k%2==0 else 0.02)
    mel=[(0,76,1),(1,79,1),(2,77,.5),(2.5,76,.5),(3,74,1),(4,72,1.5),(5.5,74,.5),(6,76,2),(8,77,1),(9,76,.5),(9.5,74,.5),(10,72,1),(11,74,1),(12,76,1),(13,74,1),(14,72,2)]
    for (x,n,d) in mel: bell((32+x)*b,T,n,d)
    p=T.buf; d=int(SR*b*0.75); T.buf=p+np.roll(p,d)*0.0
    save(T.buf,out)
elif which=='menu':
    # Start/Menü: schwungvoll und abenteuerlich, 118 BPM, G-Dur: G - D - Em - C, Klatschen, hüpfender Bass
    T=Track(118,16); b=T.beat
    ch=[[55,59,62],[50,54,57],[52,55,59],[48,52,55]]; roots=[43,38,40,36]
    for bar in range(16):
        c=ch[bar%4]; t0=bar*4*b
        pad(t0,T,[n+12 for n in c],4*b,g=0.026,bright=0.3)
        for k in range(8):
            if k in (1,5): continue
            bass(t0+k*b/2,T,roots[bar%4]+(12 if k in (3,7) else 0),0.5,g=0.28,saw=0.15)
        kick(t0,T,0.45); kick(t0+1.5*b,T,0.3); kick(t0+2*b,T,0.45)
        snare(t0+b,T,1.1); snare(t0+3*b,T,1.1)
        for k in range(8): hat(t0+k*b/2,T,0.012 if k%2==0 else 0.022)
        arp=[0,1,2,1,0,1,2,1]
        for k in range(8): pluck(t0+k*b/2,T,c[arp[k]]+24,g=0.07,dec=0.15)
    # eingängige Melodie, zweimal (Takt 4-7 und 12-15)
    mel=[(0,74,.5),(.5,76,.5),(1,79,1),(2,76,.5),(2.5,74,.5),(3,71,1),(4,74,1.5),(5.5,76,.5),(6,78,2),
         (8,79,.5),(8.5,78,.5),(9,76,1),(10,74,1),(11,76,1),(12,72,.5),(12.5,74,.5),(13,76,1),(14,74,2)]
    for base in (16,48):
        for (x,n,d) in mel: bell((base+x)*b,T,n,d,g=0.085)
    save(T.buf,out)
elif which=='search':
    # Gegnersuche: dramatisch, 124 BPM, d-Moll, pulsierender Bass, Toms, steigende Spannung. 8 Takte.
    T=Track(124,8); b=T.beat
    ch=[[50,53,57],[46,50,53],[48,52,55],[45,49,52]]; roots=[38,34,36,33]
    for bar in range(8):
        c=ch[bar%4]; t0=bar*4*b
        pad(t0,T,[n+12 for n in c]+[c[0]+24],4*b,g=0.03,bright=0.35)
        for k in range(16): bass(t0+k*b/4,T,roots[bar%4]+(12 if k%4==2 else 0),0.25,g=0.2,saw=0.4)
        kick(t0,T,0.5); kick(t0+b,T,0.4); kick(t0+2*b,T,0.5); kick(t0+3*b,T,0.4)
        snare(t0+b,T,1.0); snare(t0+3*b,T,1.0)
        for k in range(16): hat(t0+k*b/4,T,0.01 if k%2 else 0.018)
        if bar%4==3:
            for k,n in enumerate([45,48,50,53]): tom(t0+3*b+k*b/4,T,n,0.32)
        # Puls-Ostinato
        for k in range(8): pluck(t0+k*b/2,T,c[0]+24 if k%2==0 else c[2]+24,g=0.06,dec=0.12)
    save(T.buf,out)
elif which=='click':
    # weiches, tiefes "Tock" wie Holz, ohne harten Anschlag
    n=int(SR*0.09); t=np.arange(n)/SR; f=560*np.exp(-t/0.05)+380
    x=(np.sin(2*np.pi*np.cumsum(f)/SR)+0.15*np.sin(2*np.pi*2*np.cumsum(f)/SR))*np.minimum(1,t/0.003)*np.exp(-t/0.022)*0.5
    x=np.concatenate([x,np.zeros(int(SR*0.02))])
    st=np.stack([x,x],1)
    with wave.open(out,'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((st*32767).astype('<i2').tobytes())
elif which=='success':
    n=int(SR*1.2); x=np.zeros(n)
    for k,note in enumerate([72,76,79,84]):
        s0=int(SR*k*0.09); m=n-s0; t=np.arange(m)/SR; f=midi(note)
        x[s0:]+=(np.sin(2*np.pi*f*t)+0.3*np.sin(2*np.pi*2*f*t))*np.exp(-t/0.35)*0.22
    x=x/np.max(np.abs(x))*0.7; st=np.stack([x,x],1)
    with wave.open(out,'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((st*32767).astype('<i2').tobytes())
