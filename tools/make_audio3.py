"""The small sounds of version 3 (wings, sparkles, birds, stickers...). Writes only its own files:  python tools/make_audio3.py"""
import os,wave,math,numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));SR=44100;rng=np.random.default_rng(11)
def save(k,x):
    x=np.asarray(x);x=x/max(1e-9,np.abs(x).max())*.7;w=wave.open(f'assets/sfx/{k}.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype('<i2').tobytes());w.close();print(k,round(len(x)/SR,2))
def lp(x,fc):X=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/SR);return np.fft.irfft(X/(1+(f/fc)**4)**.5,len(x))
def sil(d):return np.zeros(int(d*SR))
def add(o,x,at,g=1):i=int(at*SR);n=min(len(x),len(o)-i);o[i:i+n]+=x[:n]*g
def bell(f,d,fm=.9):t=np.arange(int(d*SR))/SR;return (np.sin(2*np.pi*f*t+fm*np.exp(-t*14)*np.sin(2*np.pi*f*2.76*t))+.25*np.sin(2*np.pi*f*2*t)*np.exp(-t*8))*np.exp(-t*5.5/d*.9)*np.clip(t/.002,0,1)
def noise(d,lo,hi,dec):n=int(d*SR);t=np.arange(n)/SR;z=rng.normal(size=n);z=lp(z,hi)-lp(z,lo);return z/np.abs(z).max()*np.exp(-t*dec)*np.clip(t/.002,0,1)
fr=lambda n:440*2**((n-69)/12)
o=sil(.42)                                            # soft wings
for i in range(7):add(o,noise(.05,200,1900,48),i*.047,.9-.09*i)
save('flutter',o)
o=sil(1.0)                                            # a pinch of stars
for i,n in enumerate((88,93,95,100,98,105)):add(o,bell(fr(n),.55,.5),i*.055,.5-.04*i)
save('sparkle',o)
o=sil(.62)                                            # a small bird: three quick bent whistles
for at,a,b,d in((0,3300,4700,.07),(.11,4600,3500,.08),(.23,3500,5000,.06),(.31,4900,4200,.09)):
    n=int(d*SR);q=np.arange(n)/n;f=a+(b-a)*q+160*np.sin(q*22);add(o,np.sin(2*np.pi*np.cumsum(f)/SR)*np.sin(np.pi*q)**.8,at,.8)
save('tweet',o)
o=sil(.22);add(o,noise(.10,700,5200,46),0,1);add(o,noise(.10,900,4000,60),.012,.7);t=np.arange(int(.08*SR))/SR;add(o,np.sin(2*np.pi*(260*t-900*t*t))*np.exp(-t*50),0,.5);save('clap',o)      # two paws meet
o=sil(.30);n=int(.16*SR);q=np.arange(n)/n;z=lp(rng.normal(size=n),7000)-lp(rng.normal(size=n),900);add(o,z/np.abs(z).max()*q**1.6*(1+.5*np.sign(np.sin(q*170))),0,.6);add(o,noise(.05,300,2600,70),.165,1);save('peel',o)      # a sticker comes off and goes on
o=sil(.55)
for i in range(3):
    t=np.arange(int(.09*SR))/SR;add(o,(np.sin(2*np.pi*640*t)+.6*np.sin(2*np.pi*1490*t))*np.exp(-t*60)+.3*noise(.09,800,5000,90),i*.15,1 if i<2 else .7)
save('knock',o)                                       # at the window pane
o=sil(1.9)                                            # look what you won
for n,at,d in((67,0,.5),(72,.13,.5),(76,.26,.5),(79,.39,1.3),(84,.39,1.4),(76,.39,1.3)):
    m=int(d*SR);t=np.arange(m)/SR;f=fr(n);x=sum(np.sin(2*np.pi*f*k*t*(1+.0006*k))/k**1.5 for k in range(1,7))*np.clip(t/.012,0,1)*np.exp(-t*2.6);add(o,x,at,.42)
for i,n in enumerate((91,96,100,103)):add(o,bell(fr(n),.8,.4),.55+i*.08,.16)
save('tada',o)
