"""Original tunes, effects and meows, re-recorded at 44.1 kHz stereo from the handheld's note tables.
python tools/make_audio.py FFMPEG"""
import os,re,sys,math,subprocess,wave,numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));SR=44100;rng=np.random.default_rng(7);FF=sys.argv[1]
src=open('tools/art_src/songs.txt',encoding='utf8').read()
NAMES='theme zoom tower laser fish duel lofi town shop stack beat copy yarn pilot cafe cups glide whack slope'.split()
def save(path,x,sr=SR):
    x=np.asarray(x);x=x/max(1e-9,np.abs(x).max())*.86 if np.abs(x).max()>.86 else x
    st=x.ndim>1;w=wave.open(path,'wb');w.setnchannels(2 if st else 1);w.setsampwidth(2);w.setframerate(sr);w.writeframes((x*32767).astype('<i2').tobytes());w.close()
def parse(s):
    out=[];nt=[9,11,0,2,4,5,7]
    for a,b in re.findall(r'(\S+) (\S)',s):
        L=int(b,36);n=None
        if a!='-':n=nt[ord(a[0])-97]+(1 if '#' in a else 0)+12*(int(a[-1])+1)
        out.append((n,L))
    return out
def lp(x,fc):    # gentle FFT low-pass
    X=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/SR);return np.fft.irfft(X/(1+(f/fc)**4)**.5,len(x))
def tone(w,f,d,soft):
    rel=.35 if soft else .16;n=int((d+rel)*SR);t=np.arange(n)/SR;vib=1+.0025*np.sin(2*np.pi*5.2*t)*np.clip(t*3-.6,0,1);ph=2*np.pi*np.cumsum(f*vib)/SR
    if w==4:   # music box / electric piano
        x=np.sin(ph+1.1*np.exp(-t*7)*np.sin(ph*2))+.22*np.sin(ph*4)*np.exp(-t*9);e=np.exp(-t*(2.0 if soft else 3.2))
    elif w==1: # round bass or flute
        x=np.sin(ph)+.18*np.sin(2*ph)+.10*np.sin(3*ph);e=np.exp(-t*(1.4 if soft else 2.2))
    else:      # warm synth reed
        k=np.arange(1,12);duty=.5 if w==0 else .25;x=sum((np.sin(np.pi*i*duty)/i)*np.cos(ph*i)*math.exp(-i*f/5200) for i in k)*1.2;x+=.5*sum((np.sin(np.pi*i*duty)/i)*np.cos(ph*1.004*i)*math.exp(-i*f/5200) for i in k);e=np.exp(-t*2.4)
    a=.004 if w==4 else .010;e=e*np.clip(t/a,0,1)*np.clip((d+rel-t)/rel,0,1)**1.5*np.where(t>d,.6,1);return x*e
def drum(c):
    if c=='x':t=np.arange(int(.28*SR))/SR;return np.sin(2*np.pi*(48*t+9*(1-np.exp(-t*26))))*np.exp(-t*15)*.95
    if c=='s':t=np.arange(int(.2*SR))/SR;nz=rng.normal(size=len(t));return (nz-lp(nz,900))*np.exp(-t*24)*.26+np.sin(2*np.pi*190*t)*np.exp(-t*30)*.35
    t=np.arange(int(.06*SR))/SR;nz=rng.normal(size=len(t));return (nz-lp(nz,6500))*np.exp(-t*70)*.22
IR=None
def reverb(x,amt):
    global IR
    if IR is None:
        n=int(1.3*SR);t=np.arange(n)/SR;IR=[lp(rng.normal(size=n)*np.exp(-t*4.6),4200) for _ in range(2)];IR=[i/np.sqrt((i**2).sum()) for i in IR]
    out=np.empty_like(x);N=len(x)
    for c in(0,1):   # circular, so loops join without a gap
        h=np.zeros(N);m=min(N,len(IR[c]));h[:m]=IR[c][:m];out[:,c]=x[:,c]+amt*np.fft.irfft(np.fft.rfft(x[:,c])*np.fft.rfft(h),N)
    return out
def songs():
    os.makedirs('assets/music',exist_ok=True);L=[l for l in src.split('\n') if l.strip().startswith('{') and re.match(r'\s*\{\d+,\{\{',l)]
    assert len(L)==19,len(L)
    for nm,l in zip(NAMES,L):
        bpm=int(re.match(r'\s*\{(\d+)',l)[1]);tr=re.findall(r'\{"([^"]*)",(\d),([\d.]+)f?,\d+\}',l);dm=re.search(r'\},"([xsh.]+)"\}',l);dm=dm[1] if dm else None;st=60/bpm/4;soft=nm in('theme','fish','lofi','town','glide','yarn')
        T=[(parse(a),int(b),float(c)) for a,b,c in tr];ml=sum(x[1] for x in T[0][0]);rep=2 if ml*st*2<75 else 1;tot=ml*rep;sw=.16 if nm=='lofi' else 0
        N=int(tot*st*SR);buf=np.zeros((N,2));tm=lambda s:(s+(sw if s%2 else 0))*st
        def mix(x,at,pan,g):
            i=(int(at*SR)+np.arange(len(x)))%N;np.add.at(buf,(i,0),x*g*math.cos(pan));np.add.at(buf,(i,1),x*g*math.sin(pan))
        for k,(nn,w,vol) in enumerate(T):
            pl=sum(x[1] for x in nn);s=0
            if vol==0 or pl==0:continue
            while s<tot:
                for n,d in nn:
                    if s>=tot:break
                    if n is not None:
                        f=440*2**((n-69)/12);g=vol*(2.0 if w in(0,3) else 1.25)*(1 if k else 1.1);x=tone(w,f,d*st*.94,soft);mix(x,tm(s),[.78,.785,.55][k] if k!=2 else (.45 if (s//2)%2 else 1.12),g)
                        if k==0 and s>=ml:mix(tone(4,f*2,d*st*.8,soft),tm(s)+st*.02,1.05,vol*.30)      # second time round: a sparkle on top
                    s+=d
        if dm:
            D={c:drum(c) for c in 'xsh'}
            for s in range(tot):
                c=dm[s%len(dm)]
                if c!='.':mix(D[c],tm(s),.785 if c!='h' else .95,.62 if nm!='lofi' else .36)
        buf=reverb(buf,.30 if soft else .16);buf=np.tanh(buf/np.abs(buf).max()*1.25)*.72
        if nm=='lofi':
            for c in(0,1):buf[:,c]=lp(buf[:,c],3800)
            buf+=lp(rng.normal(size=N),2500)[:,None]*.008
        save('build/_m.wav',buf);subprocess.run([FF,'-y','-loglevel','error','-i','build/_m.wav','-c:a','libvorbis','-q:a','3',f'assets/music/{nm}.ogg'],check=True)
def V(w,a,b,d,v,dl=0):return (w,a,b,d,v,dl)
fr=lambda n:440*2**((n-69)/12)
def fx():
    S=dict(move=[V(1,740,880,.05,.35)],ok=[V(1,880,880,.05,.4),V(1,1318,1318,.09,.4,.05)],back=[V(1,660,440,.09,.35)],coin=[V(4,988,988,.06,.4),V(4,1319,1319,.30,.45,.05)],buy=[V(4,fr(72+n),fr(72+n),.22,.4,i*.07) for i,n in enumerate((0,4,7,12))],no=[V(1,196,165,.18,.5)],
     jump=[V(1,360,880,.14,.45)],land=[V(5,300,80,.08,.5)],glass=[V(2,1,1,.12,.38)]+[V(4,2100*k,1800*k,.25,.16,i*.035) for i,k in enumerate((1,1.35,1.6,1.15))],clank=[V(3,310,240,.13,.28),V(3,523,470,.17,.16),V(2,1,1,.05,.35)],wood=[V(1,240,90,.09,.7),V(5,1,1,.12,.6)],soft=[V(5,1,1,.12,.7)],
     boom=[V(5,1,1,.7,1),V(1,150,34,.5,.9),V(2,1,1,.18,.35)],steel=[V(3,180,170,.4,.4),V(3,271,268,.45,.3),V(2,1,1,.1,.5)],pour=[V(2,1,1,.04,.16,i*.05) for i in range(7)],splash=[V(2,1,1,.30,.3),V(4,420,900,.12,.25)],bubble=[V(4,480,1100,.07,.35)],crack=[V(2,1,1,.05,.6),V(1,190,60,.1,.7)],pop=[V(4,300,1300,.08,.6)],
     gift=[V(4,fr(76+n),fr(76+n),.28,.34,i*.09) for i,n in enumerate((0,3,7,10,12))],thunder=[V(5,1,1,2.2,.9),V(5,1,1,1.0,.6,.35)],bite=[V(3,1200,1500,.05,.25),V(3,1200,1500,.05,.25,.08)],reel=[V(3,150,170,.03,.2)],swipe=[V(2,1,1,.09,.3),V(4,900,300,.09,.3)],hit=[V(1,300,70,.12,.8),V(2,1,1,.07,.5)],duck=[V(4,700,350,.08,.35)],
     win=[V(4,fr(72+n),fr(72+n),.28,.34,i*.1) for i,n in enumerate((0,4,7,12,7,12))],lose=[V(1,fr(67-i*3),fr(66-i*3),.24,.42,i*.17) for i in range(3)],crunch=[V(2,1,1,.04,.4),V(2,1,1,.05,.32,.09),V(2,1,1,.04,.3,.2)],page=[V(2,1,1,.13,.14)],combo=[V(4,fr(79),fr(84),.14,.42),V(4,fr(84),fr(91),.18,.36,.08)],whoosh=[V(5,1,1,.7,.7),V(4,1400,180,.7,.2)],bell=[V(4,1760,1755,.7,.3),V(4,2637,2630,.5,.16)],key=[V(2,1,1,.012,.2)],shutter=[V(2,1,1,.03,.5),V(2,1,1,.05,.4,.09)],rattle=[V(2,1,1,.03,.4,i*.055) for i in range(6)])
    os.makedirs('assets/sfx',exist_ok=True)
    for k,vs in S.items():
        n=int((max(v[3]+v[5] for v in vs)+.12)*SR);o=np.zeros(n)
        for w,a,b,d,v,dl in vs:
            m=int(d*SR);q=np.arange(m)/m;t=q*d;e=(1-q)*(1-q*.5)*np.clip(t/.002,0,1);p=2*np.pi*np.cumsum(a+(b-a)*q)/SR
            if w==2:s=lp(rng.normal(size=m),9000)*.6
            elif w==5:z=rng.normal(size=m);s=lp(z,260)*7;s=s/max(1,np.abs(s).max())*1.2
            elif w==4:s=np.sin(p)+.15*np.sin(2*p)*np.exp(-q*5)
            elif w==1:s=np.sin(p)+.2*np.sin(3*p)/2
            else:s=np.tanh(np.sin(p)*2.4)*.8
            i=int(dl*SR);o[i:i+m]+=s*e*v*.7
        o=np.convolve(o,[1]) ;save(f'assets/sfx/{k}.wav',o)
    # rain, purr
    N=SR*4;z=rng.normal(size=N);r=lp(z,3000)-lp(z,300);r+=sum(np.roll(np.pad(np.sin(2*np.pi*f*np.arange(900)/SR)*np.exp(-np.arange(900)/120),(0,N-900)),s)*.5 for f,s in zip(rng.uniform(900,2600,120),rng.integers(0,N,120)));save('assets/sfx/rain.wav',r*.12)
    N=SR*2;t=np.arange(N)/SR;br=.75+.25*np.sin(2*np.pi*.5*t);g=np.maximum(0,np.sin(2*np.pi*25*t))**1.4;z=lp(rng.normal(size=N),420);p=z/np.abs(z).max()*g*br+.25*np.sin(2*np.pi*50*t)*g*br;save('assets/sfx/purr.wav',p*.8)
def meows():
    sr=22050;base=[520,430,480,610,400,560,350,570];kinds=['hi','ask','angry','happy','sad','chirp']
    for c,p in enumerate(base):
        for kd in kinds:
            p0,p1,p2,d=p*.86,p*1.18,p*.74,.48
            if kd=='ask':p2=p*1.30;d=.58
            if kd=='angry':p0,p1,p2,d=p*.7,p*.8,p*.5,.36
            if kd=='happy':p1=p*1.35;d=.34
            if kd=='sad':p1,p2,d=p*1.05,p*.58,.82
            if kd=='chirp':p0,p1,p2,d=p,p*1.5,p*1.7,.18
            n=int(d*sr);o=np.zeros(n+200);ph=0;a1=a2=b1=b2=c1=c2=0.
            for i in range(n):
                q=i/n;f=p0+(p1-p0)*q/.35 if q<.35 else p1+(p2-p1)*(q-.35)/.65;f*=1+.018*math.sin(i/sr*38);ph=(ph+f/sr)%1;s=(ph*2-1)*.6*(1 if ph<.7 else .6)+rng.normal()*.035
                F1=500+q*3300 if q<.18 else 1100 if q<.55 else 1100-(q-.55)*1300;F2=1500+q*5500 if q<.18 else 2500 if q<.45 else 2500-(q-.45)*2700
                w1,w2=2*math.pi*F1/sr,2*math.pi*F2/sr;r1,r2=.955,.945;y1=s*(1-r1)*1.8+2*r1*math.cos(w1)*a1-r1*r1*a2;a2,a1=a1,y1;y2=s*(1-r2)*1.4+2*r2*math.cos(w2)*b1-r2*r2*b2;b2,b1=b1,y2
                w3=2*math.pi*3900/sr;y3=s*.03+2*.93*math.cos(w3)*c1-.93**2*c2;c2,c1=c1,y3
                e=q/.1 if q<.1 else (1-q)/.3 if q>.7 else 1;o[i]=(y1+y2*.8+y3*.35)*e
            save(f'assets/sfx/meow_{c}_{kd}.wav',o/np.abs(o).max()*.8,sr)
os.makedirs('build',exist_ok=True);songs();fx();meows();print('ok')
