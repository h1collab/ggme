import csv,os,re,sys,time,subprocess as s
from pathlib import Path
os.environ['OMP_THREAD_LIMIT']='1'
from PIL import Image, ImageChops, ImageStat, ImageOps, ImageEnhance
import xml.etree.ElementTree as ET
apk,pkg,tag=sys.argv[1:]
out=Path(os.environ['RESULT_DIR']); adb=os.environ['ADB_BIN']; dev=os.environ['SERIAL']
def a(*p,t=65):return s.check_output([adb,'-s',dev,*p],timeout=t,stderr=s.STDOUT)
def sh(*p,t=65):return a('shell',*p,t=t)
def getshot(name):
    p=out/f'{tag}-{name}.png'
    p.write_bytes(a('exec-out','screencap','-p',t=30))
    return p
def ocr(p,psm='11'):
    try: return s.check_output(['tesseract',p,'stdout','--psm',psm],stderr=s.DEVNULL,text=True,timeout=25)
    except s.TimeoutExpired: return ''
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
def seeded_level1(title_pid):
    # Disposable emulator only: test the actual Continue flow with a known Level 1 checkpoint.
    sh('am','force-stop',pkg)
    local=out/'level1-test-checkpoint.cfg'
    local.write_text('[game]\nstage=2\nstage_mask=0\n\n[options]\nsound=true\n\n[survey]\nseed=199302\n')
    locations=sh('run-as',pkg,'find','files','-name','below-zero.cfg').decode().splitlines()
    assert len(locations)==1,('Could not find the Level 0 test save',locations)
    save=locations[0]
    assert re.fullmatch(r'files/[A-Za-z0-9_./-]+/below-zero\.cfg|files/below-zero\.cfg',save),save
    s.run([adb,'-s',dev,'shell','run-as',pkg,'dd','of='+save],input=local.read_bytes(),check=True,timeout=20,capture_output=True)
    sh('run-as',pkg,'rm','-f',str(Path(save).with_name('level-transfer.cfg')))
    start()
    for j in range(52):
        time.sleep(1)
        q=getshot(f'garage-title-{j:02d}')
        words=ocr(q).upper()
        if 'CONTINUE' in words and 'BACKROOMS' in words:
            (out/f'{tag}-garage-title.png').write_bytes(q.read_bytes())
            tapped=False
            try: tapped=click_words(q,'CONTINUE')
            except s.TimeoutExpired: pass
            if not tapped:
                with Image.open(q) as frame:
                    w,h=frame.size
                sh('input','tap',str(int(w*.13)),str(int(h*.507)))
            break
        if not alive():return
    else:return
    for j in range(42):
        time.sleep(1)
        q=getshot(f'garage-{j:02d}')
        words=ocr(q).upper()
        if 'POWER BREAKERS' in words and 'NEXT /' not in words:
            (out/f'{tag}-level-1.png').write_bytes(q.read_bytes())
            stable_pid=alive()
            time.sleep(18)
            q=getshot('level-1-soak')
            if stable_pid and stable_pid != title_pid and alive()==stable_pid and 'POWER BREAKERS' in ocr(q).upper():
                print('LEVEL1_PASS: checkpoint loaded from the menu and patrol stage remained live across four ambient wraps',flush=True)
                atlas(stable_pid,q,1)
            return
        if not alive():return
def start():
    comp=sh('cmd','package','resolve-activity','--brief',pkg).decode().strip().splitlines()[-1]
    if '/' not in comp:raise ValueError(comp)
    print(sh('am','start','-W','-n',comp,t=95).decode(),flush=True)
def click_words(p,needle,region=None):
    rows=csv.DictReader(s.check_output(['tesseract',p,'stdout','--psm','11','tsv'],stderr=s.DEVNULL,text=True,timeout=25).splitlines(),delimiter='\t',quoting=csv.QUOTE_NONE)
    for r in rows:
        if r.get('text','').upper() == needle:
            x,y=int(r['left'])+int(r['width'])//2,int(r['top'])+int(r['height'])//2
            if region:
                with Image.open(p) as im:
                    width,height=im.size
                if not (region[0]<=x/width<=region[2] and region[1]<=y/height<=region[3]): continue
            sh('input','tap',str(x),str(y));return True
    return False
def atlas(pid, playing, level):
    def coordinate(x,y):
        return str(round(x*w)),str(round(y*h))
    def frame(name, predicate=None, limit=8):
        for attempt in range(limit):
            time.sleep(.65 if attempt==0 else .78)
            assert alive()==pid,(level,name,'process changed')
            picture=getshot(f'map-{level}-{name}' if attempt==0 else f'map-{level}-{name}-{attempt:02d}')
            if predicate is None or predicate(picture): return picture
        raise AssertionError((level,name,ocr(picture),gold(picture)))
    def gold(p):
        with Image.open(p) as im:
            im=im.convert('RGB')
            pts=[(x,y) for y in range(int(h*.24),int(h*.76))
                 for x in range(int(w*.24),int(w*.76))
                 if (lambda c:c[0]>205 and 125<c[1]<225 and c[2]<139)(im.getpixel((x,y)))]
        if len(pts)<20: return None
        return sum(x for x,y in pts)/len(pts),sum(y for x,y in pts)/len(pts)
    def is_open(p):
        text = ocr(p).upper()
        return ('LIVE SURVEY' in text or 'LIVE SURVE' in text or 'UNEXPLORED' in text) and gold(p) is not None
    with Image.open(playing) as im:
        w,h=im.size
    def open_map(name):
        # The landscape HUD plate spans x≈1000–1110. Use the center of the
        # keycap and give slow software-GPU frames time to display the sheet.
        sh('input','touchscreen','swipe',*coordinate(.82,.071),*coordinate(.82,.071),'170')
        return frame(name,is_open,limit=14)
    initial=open_map('open')
    start=gold(initial)
    def moved_right(p):
        moved=gold(p)
        return bool(moved and moved[0]-start[0]>w*.065 and moved[1]-start[1]>h*.035)
    def centered(p):
        point=gold(p)
        return bool(point and abs(point[0]-start[0])+abs(point[1]-start[1])<12)
    sh('input','touchscreen','swipe',*coordinate(.45,.42),*coordinate(.56,.49),'570')
    frame('panned',moved_right)
    sh('input','touchscreen','swipe',*coordinate(.93,.832),*coordinate(.93,.832),'170')
    reset=frame('recenter',centered)
    with Image.open(reset) as img:
        original=img.convert('RGB').crop((int(w*.29),int(h*.27),int(w*.71),int(h*.76)))
    def visibly_zoomed(p):
        if not centered(p): return False
        with Image.open(p) as img:
            after=img.convert('RGB').crop((int(w*.29),int(h*.27),int(w*.71),int(h*.76)))
        return max(ImageStat.Stat(ImageChops.difference(original,after)).mean)>.65
    sh('input','touchscreen','swipe',*coordinate(.631,.832),*coordinate(.631,.832),'170')
    frame('zoom',visibly_zoomed)
    objective='FIND RECORDERS' if level==0 else 'POWER BREAKERS'
    def playing_again(p):
        return objective in ocr(p).upper()
    sh('input','touchscreen','swipe',*coordinate(.938,.074),*coordinate(.938,.074),'170')
    frame('closed',playing_again)
    open_map('reopen')
    sh('input','keyevent','4')
    frame('resume',playing_again)
    print(f'MAP{level}_PASS: touch open, drag, recenter, zoom, Back and same process',flush=True)

def c324_walkout():
    # Seed only the checkpoint at the open landing. Local smoke tests collecting and
    # actually reading each document, transit from Level 188, and all lift stops.
    sh('am','force-stop',pkg)
    local=out/'c324-floor-1000-checkpoint.cfg'
    local.write_text('[game]\nstage=324\narchive_mask=255\narchive_read_mask=255\nc324_at_landing=true\n\n[options]\nsound=true\n')
    locations=sh('run-as',pkg,'find','files','-name','below-zero.cfg').decode().splitlines()
    assert len(locations)==1,('Could not locate disposable emulator checkpoint',locations)
    save=locations[0]
    assert re.fullmatch(r'files/[A-Za-z0-9_./-]+/below-zero\.cfg|files/below-zero\.cfg',save),save
    s.run([adb,'-s',dev,'shell','run-as',pkg,'dd','of='+save],input=local.read_bytes(),check=True,timeout=20,capture_output=True)
    sh('run-as',pkg,'rm','-f',str(Path(save).with_name('level-transfer.cfg')))
    start()
    for j in range(40):
        time.sleep(1)
        title=getshot(f'c324-title-{j:02d}')
        words=ocr(title).upper()
        if 'CONTINUE' in words and 'BACKROOMS' in words:break
        assert alive(),'C-324 checkpoint title process stopped'
    else: raise AssertionError('C-324 Continue not shown')
    def key_at(p,x,y):
        with Image.open(p) as frame:
            w,h=frame.size
        return str(round(x*w)),str(round(y*h))
    pid=alive()
    def view_until(label, recognize, n=18):
        for attempt in range(n):
            time.sleep(.65 if attempt==0 else .8)
            assert alive()==pid,(label,'process changed')
            picture=getshot(f'c324-{label}-{attempt:02d}')
            terms=ocr(picture).upper()
            if recognize(terms):
                (out/f'{tag}-c324-{label}.png').write_bytes(picture.read_bytes())
                return picture
        raise AssertionError((label,'did not render expected screen',terms))
    def press(p,x,y):
        at=key_at(p,x,y)
        sh('input','touchscreen','swipe',*at,*at,'170')
    def has_archive(terms):
        return bool(re.search(r'8\s*OF\s*8\s*READ',terms)) and 'DIFFICULTY' in terms
    # The condensed title font sometimes fuses FIELD ARCHIVE at native density.
    # This point is inside the actual button bounds in the settled 1280x720 capture.
    if not click_words(title,'ARCHIVE',(0.,.67,.35,.79)):
        press(title,.17,.731)
    archive=view_until('archive',has_archive)
    assert click_words(archive,'DIFFICULTY'),('Cannot find survival difficulty button',ocr(archive))
    legend=view_until('survival-index',lambda t:'SURVIVAL INDEX' in t or 'SURVIVALINDEX' in t.replace(' ',''))
    with Image.open(legend) as image:
        w,h=image.size
        cards=ImageOps.grayscale(image.crop((int(w*.30),int(h*.25),int(w*.70),int(h*.76))))
        cards=ImageEnhance.Contrast(cards).enhance(1.4)
        enlarged=out/f'{tag}-c324-survival-ocr.png'
        cards.resize((cards.width*3,cards.height*3),Image.Resampling.BICUBIC).save(enlarged)
    words=ocr(enlarged).upper().replace(' ','')
    assert all(t in words for t in ('DEADZONE','UNKNOWN','EXTREME')),('Survival classification cards did not render',words)
    if not click_words(legend,'RECORDS',(.34,.62,.65,.76)):
        press(legend,.50,.695)
    back=view_until('back-to-archive',has_archive)
    # Archive prose itself contains the word 'back'. Match only the real
    # footer action, confirmed in the native archive capture (x=760, y=548).
    if not click_words(back,'BACK',(.53,.73,.68,.84)):
        press(back,.594,.760)
    title=view_until('continue',lambda t:'CONTINUE' in t and 'BACKROOMS' in t)
    if not click_words(title,'CONTINUE'):
        press(title,.13,.507)
    for j in range(34):
        time.sleep(.9)
        landing=getshot(f'c324-arrival-{j:02d}')
        words=ocr(landing).upper().replace(' ','')
        if '1000' in words and ('STEPOUT' in words or 'WALKOUTWHEN' in words):break
        assert alive()==pid,'C-324 checkpoint process did not stay alive'
    else: raise AssertionError('C-324 Floor 1000 objective absent')
    (out/f'{tag}-c324-open-landing.png').write_bytes(landing.read_bytes())
    # No story quote before taking a real step past the doors.
    assert 'THEYNEVER' not in words
    # A slow software GPU can advance less than a metre per wall-clock second.
    # Walk until the objective disappears, rather than assuming one gesture
    # covers four game metres. Never keep swiping once the fade has started.
    def walk_forward(frame):
        sh('input','touchscreen','swipe',*key_at(frame,.20,.78),*key_at(frame,.20,.23),'4300')
    walk_forward(landing)
    saw_first=False
    attempts=1
    for j in range(42):
        time.sleep(.5 if j else .25)
        q=getshot(f'c324-finale-{j:02d}')
        words=ocr(q).upper().replace(' ','')
        if 'THEYNEVERMADEITOUT' in words: saw_first=True
        if saw_first and 'BECAUSEOFTHEM' in words and 'YOUDID' in words:
            (out/f'{tag}-c324-finale.png').write_bytes(q.read_bytes())
            assert alive()==pid
            print('C324_PASS: archive, survival index, loaded Floor 1000, real touchscreen walkout and both ending lines',flush=True)
            return
        if j in (2,6,12) and not saw_first and 'STEPOUT' in words and '1000' in words:
            attempts+=1
            print(f'C-324 objective still active after gesture, continuing forward ({attempts})',flush=True)
            walk_forward(q)
        assert alive()==pid,'C-324 ending process stopped'
    raise AssertionError('Walkout did not display both requested lines')

def dismiss_tip():
    dest='/sdcard/backrooms-qa-window.xml'
    try:
        sh('uiautomator','dump',dest,t=15)
        for node in ET.fromstring(sh('cat',dest,t=8)).iter('node'):
            if node.get('package')!='com.android.systemui': continue
            if not (node.get('resource-id','').endswith(':id/ok') or node.get('text','').lower()=='got it'): continue
            x1,y1,x2,y2=map(int,re.findall(r'\d+',node.get('bounds','')))
            sh('input','tap',str((x1+x2)//2),str((y1+y2)//2))
            return True
    except (s.CalledProcessError,s.TimeoutExpired,ET.ParseError,ValueError): pass
    return False
def visual_motion(before0,before,after):
    def crop(path):
        with Image.open(path) as im:
            w,h=im.size
            return im.convert('L').crop((int(w*.25),int(h*.20),int(w*.75),int(h*.72))).resize((160,86))
    a0,a1,a2=map(crop,[before0,before,after])
    idle=ImageStat.Stat(ImageChops.difference(a0,a1)).mean[0]
    moved=ImageStat.Stat(ImageChops.difference(a1,a2)).mean[0]
    print(f'Movement luminance difference: idle={idle:.2f}, after swipe={moved:.2f}',flush=True)
    return moved >= max(5.,idle*2.6+1.)
print('Android version / ABI:',sh('getprop','ro.build.version.release').decode().strip(),sh('getprop','ro.product.cpu.abilist').decode().strip(),flush=True)
try:
    sh('input','keyevent','KEYCODE_WAKEUP')
    sh('wm','dismiss-keyguard')
    sh('input','keyevent','82')
    sh('input','keyevent','KEYCODE_HOME')
    # Force landscape in this disposable AVD before the first Godot Activity.
    # This avoids racing a display configuration change during engine startup.
    sh('wm','user-rotation','lock','1')
    settled=0
    for attempt in range(32):
        if attempt in (5,16):
            sh('wm','dismiss-keyguard')
            sh('input','keyevent','KEYCODE_HOME')
            sh('wm','fixed-to-user-rotation','enabled')
            sh('wm','user-rotation','lock','1')
        with Image.open(getshot('android-landscape-ready')) as f:
            settled=settled+1 if f.width>f.height else 0
        if settled>=2: break
        time.sleep(1.)
    else:
        (out/'rotation-diagnostics.txt').write_bytes(sh('dumpsys','window','displays'))
        raise AssertionError('The emulator did not settle into landscape')
    sh('settings','put','global','window_animation_scale','0')
    sh('settings','put','global','transition_animation_scale','0')
    sh('settings','put','global','animator_duration_scale','0')
    sh('settings','--user','current','put','secure','immersive_mode_confirmations','confirmed')
    confirmation=sh('settings','--user','current','get','secure','immersive_mode_confirmations').decode().strip()
    print('Android immersive tutorial setting:',confirmation,flush=True)
    a('logcat','-c')
    print(a('install','-r',apk,t=120).decode(),flush=True)
    sh('am','force-stop',pkg)
    start()
    for i in range(28):
        time.sleep(4)
        p=getshot(f'start-{i:02d}')
        text=ocr(p).upper()
        if 'VIEWING FULL SCREEN' in text and (dismiss_tip() or click_words(p,'GOT')):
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
            tapped=False
            if 'START RECORDING' in text and 'PLAY LEVEL 94' in text:
                # Verified button location on the exact release's landscape title.
                with Image.open(p) as frame:
                    sw,shh=frame.size
                sh('input','tap',str(int(sw*.13)),str(int(shh*.507)))
                tapped=True
            else:
                try: tapped=click_words(p,'START')
                except s.TimeoutExpired: print('OCR button lookup timed out',flush=True)
            if tapped:
                print('START_TAP: fresh-launch Start Recording tapped',flush=True)
                saw_intro=False
                words=''
                for j in range(64):
                    q=getshot(f'scene-{j:02d}')
                    words=ocr(q).upper()
                    pid=alive()
                    print(f'{tag} scene sample {j:02d} pid={pid} '+re.sub(r'\s+',' ',words)[:240],flush=True)
                    if not saw_intro and ((('03:17' in words or '03:17' in words.replace(' ','')) and 'TERMINAL' in words and 'NEXT' not in words) or 'SIGNAL IS COMING' in words):
                        (out/f'{tag}-crt.png').write_bytes(q.read_bytes())
                        print('CRT_PASS: terminal prologue recognized',flush=True)
                        saw_intro=True
                    if 'FIND RECORDERS' in words or not pid: break
                    time.sleep(.9)
                if 'FIND RECORDERS' in words and alive():
                    q=getshot('level-0')
                    if 'FIND RECORDERS' in ocr(q).upper():
                        print('LEVEL_PASS: live Level 0 objective after fresh Start',flush=True)
                        time.sleep(2.8)
                        a0=getshot('movement-idle0')
                        time.sleep(.9)
                        a1=getshot('movement-idle1')
                        with Image.open(a1) as frame:
                            w,h=frame.size
                        x,y=int(w*.20),int(h*.73)
                        sh('input','touchscreen','swipe',str(x),str(y),str(x),str(int(h*.43)),'2000')
                        a2=getshot('movement-after')
                        if alive() and 'FIND RECORDERS' in ocr(a2).upper() and visual_motion(a0,a1,a2):
                            print('MOVEMENT_PASS: Level 0 scene responded to movement swipe',flush=True)
                        else:
                            sh('input','touchscreen','swipe',str(x),str(y),str(int(w*.35)),str(y),'1800')
                            a3=getshot('movement-side')
                            if alive() and 'FIND RECORDERS' in ocr(a3).upper() and visual_motion(a0,a1,a3):
                                print('MOVEMENT_PASS: Level 0 scene responded to sideways movement swipe',flush=True)
                        same_pid=alive()
                        if same_pid:
                            time.sleep(16)
                            stable=getshot('level0-soak')
                            if alive()==same_pid and 'FIND RECORDERS' in ocr(stable).upper():
                                print('SOAK_PASS: same Android process and playable Level 0 after at least four loop periods',flush=True)
                                atlas(same_pid,stable,0)
                                seeded_level1(same_pid)
                                c324_walkout()
            break
        if not pid and i>=1:break
    else: print('TIMEOUT: no verified menu before cutoff',flush=True)
finally:report()
