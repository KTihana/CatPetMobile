"""Coat tables: zone -> ramp. ov1 = stripe overlay, ov2 = star overlay (ramp, or None = same as zone)."""
Z=dict(base=0,blaze=1,muzzle=2,chest=3,sock=4,patchA=5,patchB=6,tailtip=7,ear=8,earin=9,nose=10,mark=11,tailmid=14,eartip=15)
def coat(base,stripe=None,star=None,**k):
    m={i:base for i in range(16)}
    for a,b in k.items():m[Z[a]]=b
    return dict(m=m,stripe=stripe,star=star)
CATS=[
 dict(id='mindi',name='Mindi',var='std',eye='green',nose='rose',neck='bandana_green',coat=coat('orange','rust',muzzle='cream',chest='cream',sock='cream',tailtip='cream',earin='pink')),
 dict(id='mochi',name='Mochi',var='std',eye='sky',nose='rose',neck='collar_red_bell',coat=coat('cream',None,patchA='tan',patchB='tan',tailtip='tan',tailmid='tan',ear='tan',eartip='tan',earin='pink',muzzle='white',chest='white',sock='white')),
 dict(id='otto',name='Otto',var='std',eye='gold',nose='pink',neck='bow_red',coat=coat('black',None,blaze='white',muzzle='white',chest='white',sock='white',tailtip='white',earin='pink')),
 dict(id='patches',name='Patches',var='fold',eye='green',nose='pink',neck='bow_blue',coat=coat('white',None,patchA='orange',patchB='black',ear='orange',eartip='orange',tailmid='orange',tailtip='black',earin='orange')),
 dict(id='spooks',name='Spooks',var='fluff',eye='lime',nose='plum',neck='collar_bell',coat=coat('black',None,chest='black',earin='plum')),
 dict(id='luna',name='Luna',var='std',eye='lilac',nose='lilac',neck=None,coat=coat('lilac',None,muzzle='white',chest='white',sock='sky',patchA='sky',tailmid='sky',tailtip='glow',mark='glow',earin='pink',eartip='sky')),
 dict(id='cosmo',name='Cosmo',var='std',eye='gold',nose='gold',neck=None,coat=coat('navy',None,'gold',muzzle='blue',chest='blue',earin='purple',tailtip='night',eartip='night')),
 dict(id='commet',name='Commet',var='flame',eye='gold',nose='plum',neck=None,coat=coat('red','orange',muzzle='orange',chest='orange',sock='purple',tailmid='orange',tailtip='yellow',ear='orange',eartip='yellow',earin='purple',patchB='red',patchA='red')),
]
TOR=[0,16,32,5,21,37,6,22,38,3];SLV=[0,16,32,5,21,37]
NZ=74
def remap(cat,pal,outfit=None):
    """222-entry table: zone*3+shade -> master index (shade 0 dark, 1 base, 2 light). outfit=(rampA,rampB,sleeve)"""
    t=[]
    for z in range(NZ):
        g=None
        if z>=68:g=outfit and outfit[2];q=SLV[z-68]
        elif z>=58:g=outfit and outfit[1];q=TOR[z-58]
        elif z>=48:g=outfit and outfit[0];q=TOR[z-48]
        else:q=z
        ov,zz=q//16,q%16;co=cat['coat'];r=co['m'][zz]
        if ov==1 and co['stripe']:r=co['stripe']
        if ov==2 and co['star']:r=co['star']
        r=g or r
        t+=[pal.IDX[r]+2-s for s in range(3)]
    return t
