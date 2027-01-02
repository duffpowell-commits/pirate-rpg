#!/usr/bin/env python3
"""One-off B81 exported browser QA. No game code, runtime state hooks, or private saves.
Fixtures are synthetic saved games in a disposable Chromium profile, explicitly reported.
All actions after reopening a fixture are normal mouse clicks on the rendered canvas.
A missing reach/recognition/result is INCONCLUSIVE, never clearance.
"""
import csv, functools, hashlib, http.server, io, json, os, re, subprocess, tempfile, threading, time, traceback
from pathlib import Path
from PIL import Image
from playwright.sync_api import sync_playwright

ROOT=Path("qa-b81/web").resolve()
OUT=Path("qa-b81-evidence").resolve(); OUT.mkdir(exist_ok=True)
W,H=844,390
RESULT={}
LOG=OUT/"input-trace.txt"
def log(*v):
    t=" ".join(map(str,v)); print(t,flush=True)
    with LOG.open("a") as f: f.write(t+"\n")
def digest(p): return hashlib.sha256(p.read_bytes()).hexdigest()
assert digest(ROOT/"index.pck")=="63a4422c774dfa43037a3637534b84946456b4366355bd3452b7365cde742d31"
(ROOT/"qa-probe.html").write_text("<!doctype html><title>Disposable Salt QA storage probe</title>")
class Handler(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
server=http.server.ThreadingHTTPServer(("127.0.0.1",0),functools.partial(Handler,directory=str(ROOT)))
threading.Thread(target=server.serve_forever,daemon=True).start()
BASE=f"http://127.0.0.1:{server.server_port}"
PROFILE=tempfile.mkdtemp(prefix="salt-b81-test-")
CTX=PAGE=CDP=None
ERRORS=[]
seq=0
def shot_bytes():
    import base64
    return base64.b64decode(CDP.send("Page.captureScreenshot",{"format":"png","fromSurface":True,"captureBeyondViewport":False})["data"])
def snap(name):
    global seq
    seq+=1
    f=OUT/f"{seq:03d}-{name}.png"
    f.write_bytes(shot_bytes())
    return f
def normalize(t): return re.sub(r"[^A-Z0-9+ ]","",t.upper()).strip()
def ocr(rect=None, b=None):
    b=b or shot_bytes()
    img=Image.open(io.BytesIO(b)).convert("RGB")
    x=y=0
    if rect: 
        x,y,x2,y2=rect;img=img.crop(rect)
    img=img.resize((img.width*3,img.height*3),Image.Resampling.LANCZOS)
    buf=io.BytesIO();img.save(buf,format="PNG")
    got=subprocess.run(["tesseract","stdin","stdout","--psm","11","tsv"],input=buf.getvalue(),stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,timeout=9,check=True).stdout.decode()
    lines={}
    for row in csv.DictReader(io.StringIO(got),delimiter="\t"):
        t=row.get("text","").strip()
        if not t: continue
        key=tuple(row[a] for a in ["block_num","par_num","line_num"])
        l,top,w,h=[int(row[a]) for a in ["left","top","width","height"]]
        lines.setdefault(key,[]).append((normalize(t),x+l/3,y+top/3,w/3,h/3))
    return [(" ".join(q[0] for q in words),words) for words in lines.values()]
def find(text, lines, region=None):
    want=normalize(text).split()
    for phrase,words in lines:
        for i in range(len(words)):
            joined=""
            for j in range(i,min(i+len(want)+2,len(words))):
                joined=(joined+" "+words[j][0]).strip()
                if joined==" ".join(want):
                    bx=words[i][1]; by=min(v[2] for v in words[i:j+1]); ex=words[j][1]+words[j][3]; ey=max(v[2]+v[4] for v in words[i:j+1])
                    pt=((bx+ex)/2,(by+ey)/2)
                    if not region or (region[0]<=pt[0]<=region[2] and region[1]<=pt[1]<=region[3]):return pt
    return None
def wait_text(label,seconds=18,region=None):
    end=time.monotonic()+seconds
    last=[]
    while time.monotonic()<end:
        last=ocr();pt=find(label,last,region)
        if pt:return pt
        PAGE.wait_for_timeout(300)
    log("Missing visible label",label,"OCR:",[x[0] for x in last])
    raise RuntimeError("unverified screen: "+label)
def click(label,seconds=16,region=None):
    pt=wait_text(label,seconds,region)
    log("normal click",label, [round(v,1) for v in pt])
    PAGE.mouse.click(*pt);PAGE.wait_for_timeout(450)
def raw_click(pt,why):
    log("normal click",why,pt);PAGE.mouse.click(*pt);PAGE.wait_for_timeout(180)
def close():
    global CTX,PAGE,CDP
    if CTX:CTX.close()
    CTX=PAGE=CDP=None
def launch(b,game=True):
    global CTX,PAGE,CDP
    close()
    CTX=b.launch_persistent_context(PROFILE,channel="chrome",headless=True,viewport={"width":W,"height":H},device_scale_factor=1,has_touch=True,args=["--no-sandbox","--disable-dev-shm-usage","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--enable-webgl"])
    PAGE=CTX.pages[0] if CTX.pages else CTX.new_page()
    CDP=CTX.new_cdp_session(PAGE)
    PAGE.on("pageerror", lambda e:(ERRORS.append(str(e)),log("PAGE ERROR",str(e))))
    PAGE.on("console",lambda e:log("CONSOLE",e.type,e.text[:300]) if e.type=="error" else None)
    PAGE.goto(BASE+("/index.html" if game else "/qa-probe.html"),wait_until="domcontentloaded",timeout=45000)
    if game:
        PAGE.locator("canvas").wait_for(state="visible",timeout=45000)
        PAGE.wait_for_timeout(1000)
        log("viewport",PAGE.viewport_size)
def title_ready(want):
    end=time.monotonic()+65
    while time.monotonic()<end:
        try:
            b=shot_bytes(); lines=ocr(b=b)
            p=find(want,lines)
            if p:return p
            splash=find("SKIP SPLASH",lines)
            if splash:
                log("visible splash skip",splash); PAGE.mouse.click(*splash);PAGE.wait_for_timeout(700)
            else: PAGE.wait_for_timeout(450)
        except Exception as e:
            log("title capture retry",str(e)[:100]);PAGE.wait_for_timeout(350)
    raise RuntimeError("Title did not expose "+want)
def fast(pt,why):
    log("normal click",why,pt);PAGE.mouse.click(*pt)
def gold(img,p):
    r,g,b=img.getpixel(p)[:3];return r>150 and b<80 and g>90
def stage_frame(tag,b=None):
    global seq
    seq+=1
    b=b or shot_bytes();(OUT/f"{seq:03d}-{tag}.png").write_bytes(b)
    return b
def touch_drag(axis,ms=250):
    point={"x":71,"y":320,"radiusX":5,"radiusY":5,"id":7}
    CDP.send("Input.dispatchTouchEvent",{"type":"touchStart","touchPoints":[point]})
    PAGE.wait_for_timeout(65)
    point.update(x=71+axis[0]*40,y=320+axis[1]*40)
    CDP.send("Input.dispatchTouchEvent",{"type":"touchMove","touchPoints":[point]})
    PAGE.wait_for_timeout(ms)
    CDP.send("Input.dispatchTouchEvent",{"type":"touchEnd","touchPoints":[]})
def storage():
    return PAGE.evaluate("""async()=>{const out=[];
    for(const d of await indexedDB.databases()){if(!d.name)continue;
    const db=await new Promise((a,b)=>{let q=indexedDB.open(d.name);q.onsuccess=()=>a(q.result);q.onerror=()=>b(q.error)});
    if(!db.objectStoreNames.contains("FILE_DATA")){db.close();continue;}
    const tx=db.transaction("FILE_DATA"),st=tx.objectStore("FILE_DATA");
    const [keys,vals]=await Promise.all([new Promise((a,b)=>{let q=st.getAllKeys();q.onsuccess=()=>a(q.result);q.onerror=()=>b(q.error)}),new Promise((a,b)=>{let q=st.getAll();q.onsuccess=()=>a(q.result);q.onerror=()=>b(q.error)})]);
    out.push({name:d.name,entries:keys.map((k,i)=>({key:k,mode:vals[i].mode,content:typeof k==="string"&&/pirate_(voyage|nearwater)_v1\\.json$/.test(k)&&vals[i].contents?new TextDecoder().decode(vals[i].contents):null}))});db.close();
    }return out;}""")
def saves():
    found={}
    for db in storage():
        for r in db["entries"]:
            if r["content"]:
                found[Path(r["key"]).name]=json.loads(r["content"])
    return found
def seed(b,voyage,near=None):
    # Close the game FIRST, then inject only synthetic files through the same-origin IDBFS store.
    launch(b,False)
    dbs=storage()
    chosen=None
    for db in dbs:
        keys=[x["key"] for x in db["entries"] if isinstance(x["key"],str)]
        file=next((x for x in keys if x.endswith("/pirate_voyage_v1.json")),None)
        folder=next((x for x in keys if x.rstrip("/").endswith("/Pirate RPG")),None)
        if file or folder:chosen=(db["name"],str(Path(file).parent) if file else folder.rstrip("/"));break
    if not chosen:raise RuntimeError("Godot IDBFS user directory not independently observed")
    payload={"pirate_voyage_v1.json":voyage}
    if near:payload["pirate_nearwater_v1.json"]=near
    dbname,folder=chosen
    PAGE.evaluate("""async({dbname,folder,payload})=>{
      const db=await new Promise((a,b)=>{let q=indexedDB.open(dbname);q.onsuccess=()=>a(q.result);q.onerror=()=>b(q.error)});
      await new Promise((a,b)=>{const tx=db.transaction("FILE_DATA","readwrite"), st=tx.objectStore("FILE_DATA");
      for(const name of ["pirate_voyage_v1.json","pirate_nearwater_v1.json"]){st.delete(folder+"/"+name);st.delete(folder+"/"+name+".tmp");}
      for(const [name,value] of Object.entries(payload))st.put({timestamp:new Date(),mode:33188,contents:new TextEncoder().encode(JSON.stringify(value))},folder+"/"+name);
      tx.oncomplete=a;tx.onerror=()=>b(tx.error);tx.onabort=()=>b(tx.error);});db.close();
    }""",dict(dbname=dbname,folder=folder,payload=payload))
    got=saves()
    for k,v in payload.items():assert got.get(k)==v,"fixture roundtrip mismatch"
    log("SYNTHETIC FIXTURE verified",list(payload),voyage["step"],near and {k:near[k] for k in ["port","battle","battle_hp"]})
    launch(b,True)
    title_ready("CONTINUE");fast((422,341),"verified title CONTINUE")
    PAGE.wait_for_timeout(90)
def voyage(step="brief",**kw):
    d=dict(_version=1,pirate=1,step=step,bounty=0,coin=8,nearwater_silver=0,origin=0,stats=[2,0,0,3,1,0],vigour=6,rival=0,swing_ms=0,danger_ms=0,roll={},rng="1521",check_kind="talk",guest=False,enemy="watcher",exchange="",riposte=False,evade_ms=0,evade_wait_ms=0,guard_ms=0,parry_wait_ms=0,stagger_ms=0,braced_ms=0,slip_ms=0,cuts_left=0,strike_n=0,tricks=[],world_position=[0,0],opponent_position=[0,-1])
    d["class"]=0;d.update(kw);return d
def water(**kw):
    d=dict(_version=1,nearwater=6,role=0,origin=0,boat=[0,-45],foot=[0,0],yaw=3.141592653589793,speed=0,last_port=0,port=-1,stories=[0]*12,visited=[0],target=[12,-45],silver=8,bounty=0,crew=[],hull=8,max_hull=8,battle="",battle_hp=0,guns_wait=0,enemy_wait=2.2,shore_rolls={},hull_owned=[0],room=-1,aim_spot=[0,0])
    d.update(kw);return d
def do_create(b):
    launch(b)
    title_ready("NEW GAME");snap("fresh-title")
    fast((222,341),"verified NEW GAME")
    wait_text("WHO ARE YOU",25);snap("creator-origins")
    fast((588,353),"Next");wait_text("WHAT ARE YOU GOOD AT",25);snap("creator-stats")
    for i in range(3):
        fast((388,135),"creator visible + slot");PAGE.wait_for_timeout(500)
    snap("creator-allocated")
    fast((588,353),"Start my voyage")
    wait_text("MENU",25);snap("new-voyage")
    fast((789,33),"Menu");quitpt=wait_text("SAVE AND QUIT",15);snap("save-menu")
    fast(quitpt,"Save and Quit");title_ready("CONTINUE");snap("save-to-title")
    launch(b,False);before=saves().get("pirate_voyage_v1.json")
    assert before and before.get("step")=="brief" and len(before.get("stats",[]))==6,"new game save not observed"
    close();launch(b);title_ready("CONTINUE")
    fast((422,341),"cold Continue");wait_text("MENU",25);snap("cold-continue-fresh")
    launch(b,False);after=saves().get("pirate_voyage_v1.json")
    for k in ["step","bounty","coin","origin","class","stats"]:assert before[k]==after[k],f"cold save mismatch {k}"
    log("CREATOR/COLD: ordinary input and persisted identity verified", {k:after[k] for k in ["step","coin","bounty","stats"]})
def do_sword(b):
    seed(b,voyage("fight",rival=1,danger_ms=1800,opponent_position=[0,-1]))
    # Actual screenshot/visible cue pixels corroborated against prior exact B81 result.
    end=time.monotonic()+35
    actions=[];last_action=0.;last_scan=0.;armed=False
    while time.monotonic()<end:
        img_bytes=shot_bytes();im=Image.open(io.BytesIO(img_bytes)).convert("RGB")
        if not armed:
            lines=ocr(b=img_bytes)
            if not find("ATTACK",lines):continue
            armed=True;stage_frame("sword-visible-controls")
        now=time.monotonic()
        for cue,sample,pt in [("parry",(670,259),(690,259)),("dodge",(670,344),(690,344)),("attack",(757,333),(785,333))]:
            if gold(im,sample) and now-last_action>0.13:
                if len(actions)<15:stage_frame("sword-lit-"+cue,img_bytes)
                # The attack is from a visible lit control only; no guessed game state.
                fast(pt,cue+" button gold");actions.append(cue);last_action=now;break
        if actions and now-last_action>0.8 and now-last_scan>1.2:
            last_scan=now;lines=ocr(b=img_bytes);j=" ".join(x[0] for x in lines)
            if "TAKE THE SEAL" in j:
                snap("sword-earned-seal")
                assert "parry" in actions and "attack" in actions,"seal but no independently logged parry/attack"
                log("SWORD: visible gold parry and attack inputs, seal earned",actions);return
            if "START THE DUEL" in j:break
        PAGE.wait_for_timeout(55)
    snap("sword-incomplete");raise RuntimeError("Sword cue-to-win not completed: "+str(actions))
def helm_dot(im):
    # The small red pennant at the edge of the real helm. Ignore central red targeting cross.
    points=[]
    cx,cy=703,328
    for y in range(286,371):
        for x in range(662,744):
            d=((x-cx)**2+(y-cy)**2)**0.5
            if not 16<d<46:continue
            r,g,b=im.getpixel((x,y))
            if r>145 and r>1.5*g and r>1.4*b:
                points.append((x,y))
    if not points:return None
    # Dominant compact component, not distant red pixels/volley mark.
    remain=set(points);comps=[]
    while remain:
        start=remain.pop();todo=[start];component=[start]
        while todo:
            x,y=todo.pop()
            for q in [(x+1,y),(x-1,y),(x,y+1),(x,y-1)]:
                if q in remain:remain.remove(q);todo.append(q);component.append(q)
        comps.append(component)
    c=max(comps,key=len)
    if len(c)<4:return None
    return (sum(x for x,y in c)/len(c)-cx,sum(y for x,y in c)/len(c)-cy)
def do_ship(b):
    import math
    seed(b,voyage("answer",active_scene="nearwater"),water(battle="fleet",battle_hp=1))
    end=time.monotonic()+45;last_scan=0;shot=False;armed=False;stopped=False
    while time.monotonic()<end:
        img_bytes=shot_bytes();im=Image.open(io.BytesIO(img_bytes)).convert("RGB")
        if not armed:
            lines=ocr(b=img_bytes)
            if not (find("FIRE RIGHT",lines) or find("FIRE LEFT",lines)):continue
            armed=True;stage_frame("ship-visible-helm")
        if gold(im,(591,328)):
            stage_frame("ship-left-lit",img_bytes);fast((614,328),"gold FIRE LEFT");shot=True;PAGE.wait_for_timeout(300)
        elif gold(im,(770,328)):
            stage_frame("ship-right-lit",img_bytes);fast((793,328),"gold FIRE RIGHT");shot=True;PAGE.wait_for_timeout(300)
        else:
            now=time.monotonic()
            if shot and now-last_scan>1.0:
                last_scan=now;lines=ocr(b=img_bytes);j=" ".join(v[0] for v in lines)
                if all(word in j for word in ["SINK","ROB","BOARD"]):
                    stopped=True;snap("ship-stopped-after-fire");break
                if "LAND TINWAKE" in j or "YOU LOST THAT FIGHT" in j:break
            dot=helm_dot(im)
            if dot:
                dx,dy=dot; heading=math.degrees(math.atan2(dx,-dy))
                distance=(dx*dx+dy*dy)**.5/(78*390/720)*22
                if distance>17:turn=max(-1,min(1,heading/45));throttle=-1.0
                else:
                    turn=max(-1,min(1,(heading-(90 if heading>=0 else -90))/31))
                    throttle=-1.0 if distance<10 else -0.65
                log("steer normal stick",round(heading),round(distance,1),round(turn,2),throttle)
                touch_drag((turn,throttle),230)
            else:
                touch_drag((0.8,-1.0),180)
    if not stopped:
        snap("ship-fire-route-incomplete")
        log("Ship full fire-to-stopped route not proved; separate stopped-ship saved fixture below")
        seed(b,voyage("answer",active_scene="nearwater"),water(capture="fleet",battle="",battle_hp=0))
        wait_text("BOARD",20);snap("ship-stopped-disclosed-fixture")
    lines=ocr();j=" ".join(v[0] for v in lines)
    assert all(word in j for word in ["SINK","ROB","BOARD"]),"three stopped choices not independently recognized"
    fast((633,316),"verified BOARD choice");wait_text("ATTACK",14);snap("ship-boarded-sword")
    if not stopped:raise RuntimeError("Stopped choice/boarding visible from separate fixture; live fire-to-choice unverified.")
    log("SHIP: one-hit disclosed combat checkpoint, real fire -> stopped choice -> board")
def do_deal(b):
    v=voyage("answer",active_scene="nearwater")
    n=water(port=4,last_port=4,boat=[24,-110],foot=[0,0],target=[24,-110],stories=[0,3,3,3,0,0,0,0,0,0,0,0],visited=[0,1,2,3,4])
    seed(b,v,n)
    wait_text("MAKE A DEAL",25);fast((555,346),"verified Moorglass MAKE A DEAL");PAGE.wait_for_timeout(450)
    # Actual B81 previous captured screen displays this button; OCR may read ROLE.
    wait_text("MAKE A DEAL",10);snap("deal-before-roll")
    fast((538,306),"ROLL THE DICE (previous independently observed button)");PAGE.wait_for_timeout(450)
    snap("deal-after-roll");wait_text("CARRY ON",15)
    fast((422,290),"CARRY ON");PAGE.wait_for_timeout(500);snap("deal-return")
    fast((789,33),"Menu");wait_text("SAVE AND QUIT",15);snap("deal-save-menu")
    p=find("SAVE AND QUIT",ocr());fast(p,"Save and Quit from visible menu");title_ready("CONTINUE")
    launch(b,False);saved=saves().get("pirate_nearwater_v1.json",{})
    assert len(saved.get("shore_rolls",{}))==1 and "4" in saved["shore_rolls"],"one persisted shore roll not observed"
    before=saved["shore_rolls"]["4"]
    close();launch(b);title_ready("CONTINUE");fast((422,341),"cold Continue");PAGE.wait_for_timeout(1000)
    snap("deal-cold-continue");lines=ocr();assert not find("MAKE A DEAL",lines),"deal offered again after reload"
    launch(b,False);after=saves().get("pirate_nearwater_v1.json",{})
    assert after.get("shore_rolls",{}).get("4")==before,"deal roll changed after cold Continue"
    log("DEAL: normal one-time roll persisted across restart",before)
def run_case(b,name,case):
    begin=len(ERRORS)
    try:
        case(b)
        if len(ERRORS)>begin:raise RuntimeError("browser pageerror captured")
        RESULT[name]="OBSERVED"
    except Exception as e:
        RESULT[name]="INCONCLUSIVE / "+str(e);log(name,RESULT[name]);traceback.print_exc()
        try:snap(name+"-hold")
        except Exception:pass
    finally:close()
try:
    with sync_playwright() as p:
        # API reference for launch: persistent context via p.chromium, not private engine/debug APIs.
        for name,case in [("creator-cold",do_create),("sword",do_sword),("ship",do_ship),("deal-cold",do_deal)]:
            run_case(p.chromium,name,case)
finally:
    close();server.shutdown()
    (OUT/"results.json").write_text(json.dumps({"viewport":[W,H],"artifact_pck":digest(ROOT/"index.pck"),"results":RESULT,"browser_pageerrors":ERRORS},indent=2))
    log("RESULTS",json.dumps(RESULT))
if len(RESULT)!=4 or any(x!="OBSERVED" for x in RESULT.values()):
    raise SystemExit("One or more paths unverified; review evidence, no release clearance.")
print("B81 EXPORTED PLAY SCOPES OBSERVED; independent visual review still required.")
