from __future__ import annotations
import argparse
import importlib.util
import json
import marshal
import py_compile
import sys
from pathlib import Path
from original import GitStore, capture, register, require, stamp, source_identity, original, canonical
import asserts

def gate(store,number,paths):
    head=store.head()
    old=store.read(head)
    stages=old["stages"] if old else []
    require(number==len(stages)+1,"Run ASSERT 1–5 in order; new run uses new runtime repository")
    identity=source_identity()
    baseline=register("remainder")
    if old:
        require(old["source_identity"]==identity,"Source changed since ASSERT 1")
    observations=old["observations"] if old else GitStore(store.path,"refs/heads/observations").history()
    started=stamp()
    files=[capture(p) for p in paths]
    prior=stages[-1]["result"]["remainder"] if stages else baseline
    if number==1:
        require(len(files)==2,"ASSERT 1 requires YAML then YML")
        result=asserts.step1(*files,prior)
    elif number==2:
        require(len(files)==1,"ASSERT 2 requires real YML")
        result=asserts.step2(files[0],prior)
    elif number==3:
        require(len(files)==1,"ASSERT 3 receives only new YAML; reuses stored YML")
        reused=stages[1]["inputs"][0]
        result=asserts.step3(files[0],reused,*stages,baseline)
        files.append(reused)
    elif number==4:
        require(not files,"ASSERT 4 consumes all stored remainders")
        result=asserts.step4(stages,baseline,[o["payload"] for o in observations])
    else:
        require(not files,"ASSERT 5 consumes stored ASSERT 4 next_input")
        result=asserts.step5(stages[3])
    finished=stamp()
    event={"stage":number,"inputs":files,"result":result,"runtime":{"started":started,
            "finished":finished,"duration_ns":finished["monotonic_ns"]-started["monotonic_ns"],
            "python":sys.version.split()[0]},"processed":True,"executed":True,
            "verified":all(p["valid"] for p in result.get("parse",[])),
            "decided":not result["remainder"]}
    snapshot={"event":f"ASSERT_{number}","source_identity":identity,"observations":observations,
              "stages":stages+[event],"remainder_open":bool(result["remainder"])}
    commit=store.append(snapshot,head)
    return {"commit":commit,**event}

def compile_cache():
    root=Path(__file__).resolve().parent
    result={}
    for filename in ("original.py","asserts.py","runtime.py"):
        path=root/filename
        pyc=Path(py_compile.compile(str(path),doraise=True,optimize=0))
        data=pyc.read_bytes()
        require(data[:4]==importlib.util.MAGIC_NUMBER,"Wrong bytecode version")
        # Only inspect locally produced bytecode, never external marshal input.
        obj=marshal.loads(data[16:])
        require(type(obj).__name__=="code","Not a code object")
        result[filename]=str(pyc.relative_to(root))
    return result

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--repo",default="runtime.git")
    sub=parser.add_subparsers(dest="cmd",required=True)
    gatep=sub.add_parser("assert"); gatep.add_argument("number",type=int,choices=range(1,6)); gatep.add_argument("files",nargs="*")
    obs=sub.add_parser("observe")
    obs.add_argument("--owner",required=True)
    obs.add_argument("--state",choices=("true","false","unknown"),required=True)
    obs.add_argument("--statement",choices=("true","false","unknown"),required=True)
    sub.add_parser("observations")
    sub.add_parser("history"); sub.add_parser("cache"); sub.add_parser("original")
    args=parser.parse_args()
    if args.cmd=="cache": result=compile_cache()
    elif args.cmd=="original": result=original()
    else:
        store=GitStore(args.repo)
        if args.cmd=="observe":
            obs=GitStore(args.repo,"refs/heads/observations")
            value={"true":True,"false":False,"unknown":None}
            record={"event":"OBSERVATION","owner":args.owner,"runtime":stamp(),
                    "payload":{"state":value[args.state],"statement":value[args.statement]}}
            commit=obs.append(record,obs.head())
            result={"commit":commit,**record}
        elif args.cmd=="observations":
            result=GitStore(args.repo,"refs/heads/observations").history()
        else:
            result=gate(store,args.number,args.files) if args.cmd=="assert" else store.history()
    print(json.dumps(result,indent=2,ensure_ascii=False,allow_nan=False))

if __name__=="__main__": main()
