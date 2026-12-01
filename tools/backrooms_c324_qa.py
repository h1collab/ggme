import csv,os,re,sys,time,subprocess as s
from pathlib import Path
os.environ['OMP_THREAD_LIMIT']='1'
from PIL import Image, ImageChops, ImageStat, ImageOps, ImageEnhance
import xml.etree.ElementTree as ET
apk,pkg,tag=sys.argv[1:]
release_sanity=os.getenv('BACKROOMS_RELEASE_SANITY')=='1'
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
    # Supply a disposable entry checkpoint with zero archives found/read. After
    # tapping Continue, take screenshots only: no skip, interaction, or movement.
    sh('am','force-stop',pkg)
    local=out/'c324-story-entry-checkpoint.cfg'
    local.write_text('[game]\nstage=324\narchive_mask=0\narchive_read_mask=0\nc324_at_landing=false\n\n[options]\nsound=true\n')
    locations=sh('run-as',pkg,'find','files','-name','below-zero.cfg').decode().splitlines()
    assert len(locations)==1,('Could not locate disposable emulator checkpoint',locations)
    save=locations[0]
    assert re.fullmatch(r'files/[A-Za-z0-9_./-]+/below-zero\.cfg|files/below-zero\.cfg',save),save
    s.run([adb,'-s',dev,'shell','run-as',pkg,'dd','of='+save],input=local.read_bytes(),check=True,timeout=20,capture_output=True)
    sh('run-as',pkg,'rm','-f',str(Path(save).with_name('level-transfer.cfg')))
    start()
    for j in range(52):
        time.sleep(1)
        title=getshot(f'c324-title-{j:02d}')
        words=ocr(title).upper()
        if 'CONTINUE' in words and 'BACKROOMS' in words:
            if not click_words(title,'CONTINUE',(.05,.42,.37,.56)):
                with Image.open(title) as frame:
                    x,y=str(round(frame.width*.13)),str(round(frame.height*.507))
                sh('input','touchscreen','swipe',x,y,x,y,'170')
            break
        assert alive(),'C-324 checkpoint title process stopped'
    else: raise AssertionError('C-324 Continue not shown')
    pid=alive()
    saw_first=False
    saw_both=False
    for j in range(105):
        q=getshot(f'c324-film-{j:02d}')
        words=ocr(q).upper().replace(' ','').replace('\n','')
        assert alive()==pid,'C-324 cinematic process stopped'
        if not saw_both and ('THEYNEVER' in words or 'BECAUSEOF' in words):
            cropped=out/f'{tag}-c324-bottom-crop.png'
            with Image.open(q) as frame:
                w,h=frame.size
                strip=frame.crop((int(w*.05),int(h*.68),int(w*.95),int(h*.99)))
                strip.resize((strip.width*2,strip.height*2),Image.Resampling.BICUBIC).save(cropped)
            bottom=ocr(cropped).upper().replace(' ','').replace('\n','')
            if 'THEYNEVERMADEITOUT' in bottom:
                saw_first=True
                (out/f'{tag}-c324-first-line.png').write_bytes(q.read_bytes())
            if saw_first and 'BECAUSEOFTHEM' in bottom and 'YOUDID' in bottom:
                saw_both=True
                (out/f'{tag}-c324-finale.png').write_bytes(q.read_bytes())
        if saw_both and 'TOBECONTINUED' in words:
            (out/f'{tag}-c324-end.png').write_bytes(q.read_bytes())
            print('C324_PASS: native zero-read checkpoint, no interaction after Continue, both bottom quotes and TO BE CONTINUED',flush=True)
            return
        time.sleep(.65)
    raise AssertionError(('Automatic finish with bottom subtitles was not verified',saw_first,saw_both,words))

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
            if release_sanity:
                # The disposable, forced-landscape AVD has a 1280x720 title.
                # OCR occasionally skips the title button's condensed black font.
                if not click_words(p, 'ACHIEVEMENTS', (.04, .68, .34, .78)):
                    with Image.open(p) as frame:
                        w,h=frame.size
                    sh('input','tap',str(round(w*.13)),str(round(h*.733)))
                for k in range(8):
                    time.sleep(.8)
                    achievements = getshot(f'achievements-{k:02d}')
                    ach_words = ocr(achievements).upper()
                    key = re.sub(r'[^A-Z0-9]', '', ach_words)
                    if 'HIDDENACHIEVEMENT' in key and ('FIRSTEXIT' in key or 'FINDTHEFIRSTWAYOUT' in key):
                        break
                else:
                    raise AssertionError(('Visible and hidden cards were not detected', ach_words))
                assert not any(w in key for w in ('ITSAWYOU','YOUNEVERLEFT','DONTLOOKBACK','THATDOORWASNTTHERE')), ach_words
                print('ACHIEVEMENTS_UI_PASS: first exit shown and unearned hidden titles concealed',flush=True)
                if not click_words(achievements, 'BACK', (.36, .76, .64, .90)):
                    with Image.open(achievements) as frame:
                        w,h=frame.size
                    sh('input','tap',str(round(w*.5)),str(round(h*.825)))
                for k in range(8):
                    time.sleep(.8)
                    p = getshot(f'title-return-{k:02d}')
                    text = ocr(p).upper()
                    if 'START RECORDING' in text: break
                else:
                    raise AssertionError(('Could not return from achievements to title',text))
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
                                if not release_sanity:
                                    atlas(same_pid,stable,0)
                                    seeded_level1(same_pid)
                                    c324_walkout()
            break
        if not pid and i>=1:break
    else: print('TIMEOUT: no verified menu before cutoff',flush=True)
finally:report()
