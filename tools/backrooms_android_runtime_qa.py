import csv,os,re,sys,time,subprocess as s
from pathlib import Path
apk,pkg,tag=sys.argv[1:]
out=Path(os.environ['RESULT_DIR']); adb=os.environ['ADB_BIN']; dev=os.environ['SERIAL']
def a(*p,t=65):return s.check_output([adb,'-s',dev,*p],timeout=t,stderr=s.STDOUT)
def sh(*p,t=65):return a('shell',*p,t=t)
def getshot(name):
    p=out/f'{tag}-{name}.png'
    p.write_bytes(a('exec-out','screencap','-p',t=30))
    return p
def ocr(p,psm='11'):
    return s.check_output(['tesseract',p,'stdout','--psm',psm],stderr=s.DEVNULL,text=True,timeout=25)
def report():
    for name,args in [
      ('android-log.txt',('logcat','-d','-v','threadtime')),
      ('crash.txt',('logcat','-b','crash','-d')),
      ('exit-info.txt',('shell','dumpsys','activity','exit-info',pkg)),
      ('activities.txt',('shell','dumpsys','activity','activities'))]:
        try:(out/f'{tag}-{name}').write_bytes(a(*args,t=35))
        except Exception as e:print(name,type(e).__name__)
def alive():
    try:return sh('pidof',pkg,t=8).decode().strip()
    except s.CalledProcessError:return ''
def start():
    comp=sh('cmd','package','resolve-activity','--brief',pkg).decode().strip().splitlines()[-1]
    if '/' not in comp:raise ValueError(comp)
    print(sh('am','start','-W','-n',comp,t=95).decode(),flush=True)
def click_words(p,needle):
    rows=csv.DictReader(s.check_output(['tesseract',p,'stdout','--psm','11','tsv'],stderr=s.DEVNULL,text=True,timeout=25).splitlines(),delimiter='\t')
    for r in rows:
        if r.get('text','').upper() == needle:
            x,y=int(r['left'])+int(r['width'])//2,int(r['top'])+int(r['height'])//2
            sh('input','tap',str(x),str(y));return True
    return False
print('Android version / ABI:',sh('getprop','ro.build.version.release').decode().strip(),sh('getprop','ro.product.cpu.abilist').decode().strip(),flush=True)
try:
    sh('input','keyevent','82')
    sh('settings','put','global','window_animation_scale','0')
    sh('settings','put','global','transition_animation_scale','0')
    sh('settings','put','global','animator_duration_scale','0')
    a('logcat','-c')
    print(a('install','-r',apk,t=120).decode(),flush=True)
    sh('am','force-stop',pkg)
    start()
    for i in range(28):
        time.sleep(4)
        p=getshot(f'start-{i:02d}')
        text=ocr(p).upper()
        if 'VIEWING FULL SCREEN' in text and click_words(p,'GOT'):
            print('Dismissed Android system first-run full-screen tutorial',flush=True)
            time.sleep(1)
            p=getshot(f'after-system-tip-{i:02d}')
            text=ocr(p).upper()
        pid=alive()
        print(f'{tag} sample {i:02d} pid={pid} '+re.sub(r'\s+',' ',text)[:160],flush=True)
        if 'START RECORDING' in text or ('BACKROOMS' in text and 'SETTINGS' in text) or ('CONTINUE' in text and 'SETTINGS' in text):
            (out/f'{tag}-title.png').write_bytes(p.read_bytes())
            time.sleep(10)
            if not alive(): break
            print('TITLE_PASS: menu visible and process stable for 10 seconds',flush=True)
            if click_words(p,'START') or click_words(p,'CONTINUE'):
                for j in range(22):
                    time.sleep(5)
                    q=getshot(f'level-{j:02d}')
                    words=ocr(q).upper()
                    print(f'{tag} level sample {j:02d} pid={alive()} '+re.sub(r'\s+',' ',words)[:110],flush=True)
                    if 'FIND RECORDERS' in words and ('YELLOW ROOMS' in words or 'LEVEL 0' in words):
                        (out/f'{tag}-level-0.png').write_bytes(q.read_bytes())
                        print('LEVEL_PASS: title tap, CRT and playable Level 0 reached',flush=True)
                        break
                    if not alive():break
            break
        if not pid and i>=1:break
    else: print('TIMEOUT: no verified menu before cutoff',flush=True)
finally:report()
