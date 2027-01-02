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
CTX=PAGE=None
ERRORS=[]
seq=0
def snap(name):
    global seq
    seq+=1
    f=OUT/f"{seq:03d}-{name}.png"
    PAGE.screenshot(path=str(f),timeout=12000)
    return f
def normalize(t): return re.sub(r"[^A-Z0-9+ ]","",t.upper()).strip()
def ocr(rect=None):
    b=PAGE.screenshot(timeout=10000)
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
    global CTX,PAGE
    if CTX:CTX.close()
    CTX=PAGE=None
def launch(b,game=True):
    global CTX,PAGE
    close()
    CTX=b.launch_persistent_context(PROFILE,channel="chrome",headless=True,viewport={"width":W,"height":H},device_scale_factor=1,args=["--no-sandbox","--disable-dev-shm-usage","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--enable-webgl"])
    PAGE=CTX.pages[0] if CTX.pages else CTX.new_page()
    PAGE.on("pageerror", lambda e:(ERRORS.append(str(e)),log("PAGE ERROR",str(e))))
    PAGE.on("console",lambda e:log("CONSOLE",e.type,e.text[:300]) if e.type=="error" else None)
    PAGE.goto(BASE+("/index.html" if game else "/qa-probe.html"),wait_until="domcontentloaded",timeout=45000)
    if game:
        PAGE.locator("canvas").wait_for(state="visible",timeout=45000)
        PAGE.wait_for_timeout(4500)
        log("viewport",PAGE.viewport_size)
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
    click("CONTINUE",45)
    PAGE.wait_for_timeout(900)
    snap("loaded-synthetic-fixture")
def voyage(step="brief",**kw):
    d=dict(_version=1,pirate=1,step=step,bounty=0,coin=8,nearwater_silver=0,origin=0,stats=[2,0,0,3,1,0],vigour=6,rival=0,swing_ms=0,danger_ms=0,roll={},rng="1521",check_kind="talk",guest=False,enemy="watcher",exchange="",riposte=False,evade_ms=0,evade_wait_ms=0,guard_ms=0,parry_wait_ms=0,stagger_ms=0,braced_ms=0,slip_ms=0,cuts_left=0,strike_n=0,tricks=[],world_position=[0,0],opponent_position=[0,-1])
    d["class"]=0;d.update(kw);return d
def water(**kw):
    d=dict(_version=1,nearwater=6,role=0,origin=0,boat=[0,-45],foot=[0,0],yaw=3.141592653589793,speed=0,last_port=0,port=-1,stories=[0]*12,visited=[0],target=[12,-45],silver=8,bounty=0,crew=[],hull=8,max_hull=8,battle="",battle_hp=0,guns_wait=0,enemy_wait=2.2,shore_rolls={},hull_owned=[0],room=-1,aim_spot=[0,0])
    d.update(kw);return d
def do_create(b):
    launch(b)
    click("NEW GAME",75);wait_text("WHO ARE YOU",20);snap("creator-origins")
    click("NEXT");wait_text("WHAT ARE YOU GOOD AT",20);snap("creator-stats")
    for i in range(3):
        lines=ocr(); p=find("+",lines)
        if p:raw_click(p,"visible plus")
        else:
            # The two-column creator card is 1240 units centered; plus buttons at each row's right edge.
            # If OCR cannot see the glyph, use its first row slot. The subsequent point count and true save are required.
            stat=find("STRENGTH",lines) or find("BRAWN",lines)
            y=stat[1]+7 if stat else 132
            raw_click((397,y),"source creator left-column plus slot (verify value)")
        PAGE.wait_for_timeout(500)
    snap("creator-allocated")
    click("START MY VOYAGE",12);PAGE.wait_for_timeout(1000)
    wait_text("MENU",18);snap("new-voyage")
    click("MENU");click("SAVE AND QUIT");wait_text("CONTINUE",20);snap("save-to-title")
    launch(b,False);before=saves().get("pirate_voyage_v1.json")
    assert before and before.get("step")=="brief" and len(before.get("stats",[]))==6,"new game save not observed"
    close();launch(b)
    click("CONTINUE",60);wait_text("MENU",25);snap("cold-continue-fresh")
    launch(b,False);after=saves().get("pirate_voyage_v1.json")
    for k in ["step","bounty","coin","origin","class","stats"]:assert before[k]==after[k],f"cold save mismatch {k}"
    log("CREATOR/COLD: ordinary input and persisted identity verified", {k:after[k] for k in ["step","coin","bounty","stats"]})
def do_sword(b):
    seed(b,voyage("fight",rival=1,danger_ms=1100,opponent_position=[0,-1]))
    wait_text("ATTACK",20);snap("sword-visible-controls")
    raw_click((785,333),"attack while guard initially set")
    snap("sword-after-guard-cut")
    saw_parry=saw_open=False
    end=time.monotonic()+48
    while time.monotonic()<end:
        lines=ocr();joined=" ".join(x[0] for x in lines)
        if "TAKE THE SEAL" in joined:
            snap("sword-earned-seal");assert saw_parry and saw_open,"seal reached without observed parry/open cue";log("SWORD: visible cue parry/open and earned seal");return
        if "PARRY NOW" in joined:
            snap("parry-cue");raw_click((690,260),"answer PARRY NOW");saw_parry=True
        elif "OPEN" in joined and "ATTACK NOW" in joined:
            snap("open-cue");raw_click((785,333),"answer OPEN ATTACK NOW");saw_open=True
        else:PAGE.wait_for_timeout(100)
    snap("sword-incomplete")
    raise RuntimeError("Did not independently verify full sword cue-to-win route")
def do_ship(b):
    seed(b,voyage("answer",active_scene="nearwater"),water(battle="fleet",battle_hp=1))
    wait_text("FIRE RIGHT",20);snap("ship-fire-helm")
    deadline=time.monotonic()+20
    stop=False
    while time.monotonic()<deadline:
        lines=ocr();j=" ".join(v[0] for v in lines)
        if "CAN T MOVE" in j or "CANT MOVE" in j or ("SINK" in j and "ROB" in j and "BOARD" in j):stop=True;break
        pt=find("FIRE RIGHT",lines)
        if pt:raw_click(pt,"normal FIRE RIGHT")
        else:
            pt=find("FIRE LEFT",lines)
            if pt:raw_click(pt,"normal FIRE LEFT")
        PAGE.wait_for_timeout(450)
    assert stop,"did not reach stopped ship via fire input"
    snap("ship-stopped-choice")
    lines=ocr();j=" ".join(v[0] for v in lines)
    assert all(word in j for word in ["SINK","ROB","BOARD"]),"three choices not independently recognized"
    # Choose board to prove the selected route enters its real controls. This is not a full boarding victory claim.
    click("BOARD",12);wait_text("ATTACK",16);snap("ship-boarded-sword")
    log("SHIP: one-hit disclosed combat checkpoint, real fire -> stopped choice -> board")
def do_deal(b):
    v=voyage("answer",active_scene="nearwater")
    n=water(port=4,last_port=4,boat=[24,-110],foot=[0,0],target=[24,-110],stories=[0,3,3,3,0,0,0,0,0,0,0,0],visited=[0,1,2,3,4])
    seed(b,v,n)
    click("MAKE A DEAL",20);snap("deal-before-roll")
    wait_text("ROLL THE DICE",12)
    click("ROLL THE DICE");snap("deal-after-roll")
    click("CARRY ON",18);snap("deal-return")
    click("MENU",18);click("SAVE AND QUIT",18);wait_text("CONTINUE",18)
    launch(b,False);saved=saves().get("pirate_nearwater_v1.json",{})
    assert len(saved.get("shore_rolls",{}))==1 and "4" in saved["shore_rolls"],"one persisted shore roll not observed"
    before=saved["shore_rolls"]["4"]
    close();launch(b);click("CONTINUE",55);PAGE.wait_for_timeout(750)
    snap("deal-cold-continue")
    lines=ocr();assert not find("MAKE A DEAL",lines),"deal offered again after reload"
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
