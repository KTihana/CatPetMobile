"""Signs build/unsigned.apk into dist/CatPet.apk with open-source tools, then checks it.
The key and its password sit in keys/, which git ignores. Back that folder up: updates need the same key."""
import os,subprocess as sp,glob,secrets,zipfile
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
T=os.environ.get('CATPET_APK_TOOLS') or exit('Set CATPET_APK_TOOLS to a folder with a jdk*, apksig.jar and aapt2.exe. For everyday builds use the "Android dev" preset instead.');J=glob.glob(T+r'\jdk*')[0]+r'\bin'+os.sep
os.makedirs('keys',exist_ok=True);os.makedirs('build/sign',exist_ok=True);key='keys/catpet.keystore';pw='keys/catpet.pass'
run=lambda *a:sp.run(a,check=True)
if not os.path.exists(key):
    open(pw,'w').write(secrets.token_urlsafe(24))
    run(J+'keytool','-genkeypair','-keystore',key,'-storetype','PKCS12','-storepass:file',pw,'-alias','catpet','-keyalg','RSA','-keysize','3072','-validity','10950','-dname','CN=Cat Pet')
cp=T+r'\apksig.jar'
run(J+'javac','-cp',cp,'-d','build/sign','tools/Sign.java');run(J+'java','-cp','build/sign'+os.pathsep+cp,'Sign','build/unsigned.apk','dist/CatPet.apk',key,pw)
z=zipfile.ZipFile('dist/CatPet.apk');bad=[]
f=open('dist/CatPet.apk','rb')
for i in z.infolist():
    f.seek(i.header_offset+26);n,e=int.from_bytes(f.read(2),'little'),int.from_bytes(f.read(2),'little')
    o=i.header_offset+30+n+e
    if i.compress_type==0 and o%4:bad.append(i.filename)
    if i.filename.endswith('.so'):print(i.filename,'stored' if i.compress_type==0 else 'compressed','offset mod 16384 =',o%16384)
print('misaligned files:',len(bad))
print(sp.run([T+r'\aapt2.exe','dump','badging','dist/CatPet.apk'],capture_output=True,text=True).stdout[:2600])
