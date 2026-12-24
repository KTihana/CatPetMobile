"""Master palette. 0 = transparent, 1 = outline. Ramps are (light, base, dark) flat steps."""
OUT=(46,26,60)
RAMPS=dict(
 cream=('fff4dc','f5dcb4','d9ab86'),white=('ffffff','ece6f6','bdb2d8'),pink=('ffd3e2','f7a3c4','cf6a9c'),rose=('ff9dbb','e8618f','b03a70'),
 red=('ff7d72','dd3f4c','9c2546'),orange=('ffbd6e','f58f3c','c25c2c'),rust=('e08a4e','b85a36','81363a'),tan=('ecc08e','cf9560','9b6448'),
 brown=('b98560','8c5a46','5f3a3c'),choc=('7a5148','573a3e','3a2634'),yellow=('fff3a0','ffd75e','e0a03c'),gold=('ffe28a','f0b544','b87a30'),
 lime=('d8f29a','a5d867','6aa550'),green=('8fdc94','55b276','2f7f62'),forest=('5da375','37775c','24504e'),mint=('d6fbe6','a4e8cb','68bfae'),
 teal=('8ae6dc','48b8bc','2c7d96'),sky=('d6f2ff','a2d8fb','6aa8e2'),blue=('86b6ff','4f7fe6','3553ac'),navy=('56649e','36427a','242a56'),
 lilac=('ecdcff','cdb0f6','9b7cd2'),purple=('bb88ee','8d58ca','5f3592'),plum=('855a9a','5c3a74','402652'),black=('5f567c','3d3558','2a2242'),
 grey=('dcdcec','aeaeca','7c7a9e'),steel=('b9c4d8','8490b0','545e82'),coral=('ffb3a0','ff8278','cc5064'),peach=('ffe2cc','ffc3a4','e4927e'),
 wood=('d9a878','b57f58','84543f'),dkwood=('9a6a58','714848','4c303c'),night=('4a4a8c','30306a','1e1e48'),glow=('fffbe0','fff0a8','ffd98a'))
NAMES=list(RAMPS);PAL=[(255,0,255),OUT]
IDX={}
for n in NAMES:
    IDX[n]=len(PAL)
    for h in RAMPS[n]:PAL.append(tuple(int(h[i:i+2],16) for i in(0,2,4)))
# untinted UI copies live at the end so night tinting never touches menus
UI=dict(ink=OUT,paper=(255,247,250),pink=(247,163,196),rose=(216,84,134),lilac=(205,176,246),mint=(140,222,190),gold=(255,206,84),red=(226,62,76),sky=(140,204,248),grey=(172,166,196),dim=(120,104,146),white=(255,255,255))
UI0=len(PAL);UIDX={}
for k,v in UI.items():UIDX[k]=len(PAL);PAL.append(v)
def c(n,s=1):return IDX[n]+s
