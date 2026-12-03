"""Five explicit CPython gates; no implicit decisions from filenames or missing data."""
from __future__ import annotations
import copy
import difflib
import json
import yaml
from original import canonical, register, require, raw_bytes, original, source_identity

class UniqueLoader(yaml.SafeLoader):
    pass

def mapping(loader,node,deep=False):
    loader.flatten_mapping(node)
    result={}
    for k,v in node.value:
        key=loader.construct_object(k,deep=deep)
        if not isinstance(key,str) or key in result:
            raise ValueError("Non-string or duplicate YAML mapping key")
        result[key]=loader.construct_object(v,deep=deep)
    return result
UniqueLoader.add_constructor(yaml.resolver.BaseResolver.DEFAULT_MAPPING_TAG,mapping)

def parse(record,ext):
    require(record["name"].endswith(ext),"Expected "+ext)
    try:
        doc=yaml.load(raw_bytes(record).decode("utf-8"),Loader=UniqueLoader)
        canonical(doc)  # non-JSON types, dates, cycles, NaN are not decision data
    except (ValueError,TypeError,UnicodeError,yaml.YAMLError,RecursionError) as e:
        return {"valid":False,"error":str(e),"claims":{}}
    claims=doc.get("decisions",{}) if isinstance(doc,dict) else {}
    return {"valid":True,"claims":claims if isinstance(claims,dict) else {}}

def same(x,y):
    return canonical(x)==canonical(y)

def eligible(claims,key):
    return key != "last_card" and key in claims and claims[key] is not None

def step1(a,b,prior):
    left,right=parse(a,".yaml"),parse(b,".yml")
    result=copy.deepcopy(prior)
    resolved={}
    for key in prior:
        if eligible(left["claims"],key) and eligible(right["claims"],key) and same(left["claims"][key],right["claims"][key]):
            resolved[key]=left["claims"][key]
            result.pop(key)
    return {"resolved":resolved,"remainder":result,"parse":[left,right]}

def step2(b,prior):
    parsed=parse(b,".yml")
    result=copy.deepcopy(prior)
    resolved={}
    if parsed["valid"]:
        for key in prior:
            if eligible(parsed["claims"],key):
                resolved[key]=parsed["claims"][key]
                result.pop(key)
    return {"resolved":resolved,"remainder":result,"parse":[parsed]}

def step3(a,b,one,two,baseline):
    require(same(step1(*one["inputs"],baseline),one["result"]),"ASSERT 1 replay mismatch")
    require(same(step2(two["inputs"][0],one["result"]["remainder"]),two["result"]),"ASSERT 2 replay mismatch")
    require(b["sha256"]==two["inputs"][0]["sha256"],"ASSERT 3 must reuse ASSERT 2 YML")
    require(raw_bytes(b)==raw_bytes(two["inputs"][0]),"YML bytes mismatch")
    left,right=parse(a,".yaml"),parse(b,".yml")
    remainder=copy.deepcopy(two["result"]["remainder"])
    prior={**one["result"]["resolved"],**two["result"]["resolved"]}
    conflicts={}
    for key,val in prior.items():
        if any(eligible(p["claims"],key) and not same(p["claims"][key],val) for p in (left,right)):
            conflicts[key]=val
            remainder[key]=baseline[key]
    resolved={}
    for key in list(remainder):
        if key not in conflicts and eligible(left["claims"],key) and eligible(right["claims"],key) and same(left["claims"][key],right["claims"][key]):
            resolved[key]=left["claims"][key]
            remainder.pop(key)
    diff=list(difflib.unified_diff(raw_bytes(b).decode("utf-8",errors="replace").splitlines(),
                                  raw_bytes(a).decode("utf-8",errors="replace").splitlines(),
                                  fromfile=b["name"],tofile=a["name"],lineterm=""))
    require(set(remainder).isdisjoint(resolved),"ASSERT 3 partition")
    require(set(baseline)==(set(prior)-set(conflicts))|set(resolved)|set(remainder),"ASSERT 3 lost remainder")
    return {"resolved":resolved,"remainder":remainder,"reopened":conflicts,"diff":diff,
            "replay_verified":True,"parse":[left,right]}

def step4(stages,baseline,records=()):
    unresolved=copy.deepcopy(stages[2]["result"]["remainder"])
    payload=original(records=records,remainder=unresolved)
    require(same(payload["remainder"],unresolved),"Lost remainder in original output")
    return {"remainder":unresolved,"next_input":payload,
            "prior_remainders":[s["result"]["remainder"] for s in stages]}

def step5(four):
    payload=four["result"]["next_input"]
    # Returning the original output supplies no additional decision evidence.
    rem=copy.deepcopy(payload["remainder"])
    require(same(rem,four["result"]["remainder"]),"Input/output handoff mismatch")
    return {"resolved":{},"remainder":rem,"decided":not rem,"next_input_sha256":
            __import__("hashlib").sha256(canonical(payload)).hexdigest(),
            "stop":True,"success":not rem}
