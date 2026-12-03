"""Accumulation model. Data is not executable; observations are not overwritten."""
from __future__ import annotations
import base64
import copy
import hashlib
import json
import math
import subprocess
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent
T = True
NOT = lambda x: not x
F = NOT(T)
compare = lambda a, b: tuple(x == y for x, y in zip(a, b, strict=True))
pair = lambda a, b: (a, b)

def canonical(value):
    return json.dumps(value, sort_keys=True, ensure_ascii=False, allow_nan=False,
                      separators=(",", ":")).encode()

def digest(raw):
    return hashlib.sha256(raw).hexdigest()

def require(condition, message):
    if not condition:
        raise AssertionError(message)

def register(name):
    return json.loads((ROOT / "registers" / (name + ".json")).read_text())

def source_identity():
    files = ["original.py","asserts.py","runtime.py","registers/reg.json","registers/remainder.json",
             "registers/ignore.json","source/accumulated-original.txt"]
    return {name: digest((ROOT / name).read_bytes()) for name in files}

def original(records=(), remainder=None):
    records = list(records)
    n = len(records)
    counts = {}
    for field in ("state", "statement"):
        vals = [r[field] for r in records]
        require(all(type(x) is bool or x is None for x in vals), "Boolean or null required")
        yes, no, unknown = (sum(x is True for x in vals), sum(x is False for x in vals),
                            sum(x is None for x in vals))
        counts[field] = {"true":yes,"false":no,"unknown":unknown,
                         "rate":yes/n if n and not unknown else None}
    reg = register("reg")
    a,b = reg["tables"].values()
    return {"ctx":[reg,True], "statistics":{"iterations":n,**counts},
            "patterns":[{"previous":i-1,"current":i,"same_state":
                          records[i-1]["state"] == records[i]["state"]
                          if None not in (records[i-1]["state"],records[i]["state"]) else None}
                         for i in range(1,n)],
            "relations":[None if None in (r["state"],r["statement"]) else
                         r["state"] == NOT(r["statement"]) for r in records],
            "table_comparison":{"original":compare(*pair(a[".yaml"],a[".yml"])),
                                "secondary":compare(*pair(b["text"],b["code.yml"]))},
            "remainder":copy.deepcopy(register("remainder") if remainder is None else remainder),
            "ignore":register("ignore"),"rem":{}}

def spiral(n,cycle,r0,growth):
    require(20 <= cycle <= 30 and r0 > 0 and n >= 0, "Invalid illustrative geometry")
    angle = 2 * math.pi * n / cycle
    r = r0 + growth*n
    return (r*math.cos(angle), r*math.sin(angle))

class GitStore:
    """Bare runtime repository: every snapshot has a parent; CAS prevents lost updates."""
    ref = "refs/heads/runtime"
    def __init__(self,path,ref=None):
        if ref is not None: self.ref=ref
        self.path = Path(path).resolve()
        if not self.path.exists():
            subprocess.run(["git","init","--bare",str(self.path)],check=True,capture_output=True)
        require(self.git("rev-parse","--is-bare-repository").strip()==b"true","Expected bare Git")
    def git(self,*args,data=None):
        return subprocess.run(["git","--git-dir",str(self.path),"-c","user.name=Runtime",
                               "-c","user.email=runtime@local.invalid",*args],input=data,
                              capture_output=True,check=True).stdout
    def head(self):
        p=subprocess.run(["git","--git-dir",str(self.path),"rev-parse","--verify",self.ref],
                         capture_output=True)
        return p.stdout.decode().strip() if p.returncode==0 else None
    def read(self,head):
        return json.loads(self.git("show",head+":snapshot.json")) if head else None
    def append(self,record,expected):
        blob=self.git("hash-object","-w","--stdin",data=canonical(record)).strip()
        tree=self.git("mktree",data=b"100644 blob "+blob+b"\tsnapshot.json\n").decode().strip()
        parents=["-p",expected] if expected else []
        commit=self.git("commit-tree",tree,*parents,"-m",record["event"]).decode().strip()
        zero="0"*len(commit)
        self.git("update-ref",self.ref,commit,expected or zero)
        return commit
    def history(self):
        head=self.head()
        if not head: return []
        return [self.read(x) for x in self.git("rev-list","--reverse",head).decode().splitlines()]

def capture(path):
    p=Path(path)
    raw=p.read_bytes()
    return {"name":p.name,"sha256":digest(raw),"bytes64":base64.b64encode(raw).decode()}

def raw_bytes(record):
    raw=base64.b64decode(record["bytes64"],validate=True)
    require(digest(raw)==record["sha256"],"Input digest mismatch")
    return raw

def stamp():
    return {"wall_ns":time.time_ns(),"monotonic_ns":time.monotonic_ns()}
