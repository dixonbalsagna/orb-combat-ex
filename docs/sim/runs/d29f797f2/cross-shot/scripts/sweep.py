# sweep.py <tree>: where a Fight (SimState.Fight, an entry of S.stage.fights) is handed to a call, or read for a field it hasn't got.
# A name is a Fight when it is bound to fights[...], looped from .fights, made by Fight.new(), or is a parameter a Fight was handed to (followed until nothing new).
import re,sys,os
root=sys.argv[1]
files=[]
for d in ("sim","net","render","ui","audio","qa","tools"):
    for b,_,fs in os.walk(os.path.join(root,d)):
        for f in fs:
            if f.endswith(".gd"): files.append(os.path.join(b,f))
cls={}; funcs={}   # (file, func) -> (params [(name,type)], lines [(n,text)])
def strip(s):
    out="";q=None;i=0
    while i<len(s):
        c=s[i]
        if q:
            if c=="\\": out+="  "; i+=2; continue
            if c==q: q=None; out+=c
            else: out+=" "
        elif c in "\"'": q=c; out+=c
        elif c=="#": break
        else: out+=c
        i+=1
    return out
def split(a):
    r=[];d=0;c=""
    for ch in a:
        if ch in "([{": d+=1
        if ch in ")]}": d-=1
        if ch=="," and d==0: r.append(c.strip()); c=""
        else: c+=ch
    if c.strip(): r.append(c.strip())
    return r
for p in files:
    t=open(p,encoding="utf-8").read().splitlines()
    m=[re.match(r"class_name\s+(\w+)",l) for l in t[:5]]; m=[x for x in m if x]
    rel=os.path.relpath(p,root).replace("\\","/")
    if m: cls[m[0].group(1)]=rel
    cur=None
    for n,l in enumerate(t,1):
        h=re.match(r"\s*(?:static\s+)?func\s+(\w+)\((.*)\)\s*(?:->.*)?:",strip(l))
        if h:
            ps=[]
            for a in split(h.group(2)):
                x=re.match(r"(\w+)\s*(?::\s*([\w.]+))?",a)
                if x: ps.append((x.group(1),x.group(2) or ""))
            cur=(rel,h.group(1)); funcs[cur]=(ps,[])
            rest=strip(l)[h.end():]
            if rest.strip(): funcs[cur][1].append((n,rest))
            continue
        if cur: funcs[cur][1].append((n,strip(l)))
FIELDS=set(); st=open(os.path.join(root,"sim/core/state.gd"),encoding="utf-8").read()
seg=re.search(r"\nclass Fight:\n(.*?)(?=\n\n\n|\nclass )",st,re.S).group(1)
FIELDS=set(re.findall(r"var (\w+)",seg))|{"get","set","get_script","get_property_list","duplicate"}
bound={k:set() for k in funcs}
handed=[]; seen=set(); why={}
changed=True
FE=r"fights\[[^\]]*(?:\[[^\]]*\][^\]]*)*\]"
while changed:
    changed=False
    for k,(ps,ls) in funcs.items():
        b=bound[k]
        for n,l in ls:
            for x in re.finditer(r"\bvar (\w+)(?:\s*:\s*[\w.]*)?\s*:?=\s*(.+)$",l):
                e=x.group(2).strip()
                if re.search(FE+r"\s*$",e) or "Fight.new()" in e or re.search(FE+r"\s+if ",e) or (e in b):
                    if x.group(1) not in b: b.add(x.group(1)); changed=True
            for x in re.finditer(r"\bfor (\w+) in (.+?):",l):
                if re.search(r"\.fights\s*$|^fights$",x.group(2).strip()) and x.group(1) not in b: b.add(x.group(1)); changed=True
            # calls, the argument a bare Fight
            for x in re.finditer(r"([\w.]+)\(",l):
                i=x.end(); d=1; j=i
                while j<len(l) and d: d+= (l[j] in "([{")-(l[j] in ")]}"); j+=1
                args=split(l[i:j-1])
                for ai,a in enumerate(args):
                    isf = a in b or re.fullmatch(r"(?:\w+\.)*"+FE,a) is not None
                    if not isf: continue
                    name=x.group(1); tgt=None
                    if "." in name:
                        c,f=name.rsplit(".",1)
                        if c in cls: tgt=(cls[c],f)
                    else: tgt=(k[0],name)
                    key=(k[0],n,name,ai)
                    ty="?"
                    if tgt in funcs and ai<len(funcs[tgt][0]):
                        pn,ty=funcs[tgt][0][ai]
                        ty=ty or "untyped"
                        if pn not in bound[tgt] and ty=="untyped": bound[tgt].add(pn); changed=True
                    if key not in seen: seen.add(key); handed.append((k[0],n,k[1],name,ai+1,a,ty))
print("files %d, functions %d, Fight-bound names %d" % (len(files),len(funcs),sum(len(v) for v in bound.values())))
print("== a Fight handed to a call (file:line, in, callee, argument, the parameter's type)")
for h in sorted(handed): print("%s:%d in %s: %s arg %d (%s) -> %s%s" % (h[0],h[1],h[2],h[3],h[4],h[5],h[6],"   <== WRONG" if h[6]=="SimState" else ""))
print("== a field read on a Fight that Fight doesn't have")
bad=0
for k,(ps,ls) in funcs.items():
    for n,l in ls:
        for v in bound[k]:
            for x in re.finditer(r"(?<![\w.])"+v+r"\.(\w+)",l):
                if x.group(1) not in FIELDS: bad+=1; print("%s:%d in %s: %s.%s" % (k[0],n,k[1],v,x.group(1)))
        for x in re.finditer(FE+r"\.(\w+)",l):
            if x.group(1) not in FIELDS: bad+=1; print("%s:%d in %s: fights[].%s" % (k[0],n,k[1],x.group(1)))
print("fields wrong: %d" % bad)
print("== bound names"); 
for k,v in sorted(bound.items()):
    if v: print("%s %s: %s" % (k[0],k[1],", ".join(sorted(v))))
