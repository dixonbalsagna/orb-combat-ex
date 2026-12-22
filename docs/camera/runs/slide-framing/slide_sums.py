"""The sums behind docs/camera/slide-framing.md. No Godot, no runs. From the repo root: python docs/camera/runs/slide-framing/slide_sums.py"""
import sys,math
sys.path.insert(0,'docs/combat/runs/blows-on-ground')
import throw_table as T, ground_table as g
A=16/9
def prof(tier,brake,deg=25,slope=0.0):
    a=math.radians(deg); v=vN=g.U*math.sqrt(g.energy(tier))*math.cos(a); tv=g.trav(math.cos(a),-math.sin(a)); C=T.C; out=[]; x=0; roll=0
    while v>T.STOP and len(out)<400:
        tum=v<C["bands"]["skidToTumble"]; ac=T.MU*brake+T.KV*v+T.GRAV*slope
        if tum:
            ac*=C["tumble"]["brakeMul"]; roll+=T.DT
            if roll>=C["tumble"]["maxSeconds"]: break
        v2=min(vN*C["slope"]["speedCap"],max(0,v-ac*T.DT)); dx=(v+v2)*.5*tv*T.DT; x+=dx; v=v2; out.append((v,dx/T.BH,x/T.BH,tum))
    return out,tv
def run(pr,P1,bud,D,P0=.10,rate=.02,acc=.0015,hold=60,DR=.006,DA=.0006):
    p=math.log(P0); dz=0; used=0; dv=0; rows=[]; goal=math.log(P1)
    for t in range(len(pr)+hold):
        dx=pr[t][1] if t<len(pr) else 0; pan=dx*math.exp(p)/A
        want_d=min(DR,math.sqrt(2*DA*max(0,D-used)),pan) if pan-DR<=bud else 0
        dv+=max(-DA,min(DA,want_d-dv)); dv=max(0,min(dv,pan)); used+=dv
        room=max(0,(bud-(pan-dv))*2); want=goal-p
        tgt=min(min(rate,room,math.sqrt(2*acc*abs(want))),want); dz+=max(-acc,min(acc,tgt-dz)); p+=dz
        rows.append((math.exp(p),pan-dv+dz/2,used))
    return rows
for tier,nm,br,sl in [(t,n,b,0) for t in (1,2,3,4) for n,b in (('soil',T.SOIL),('rock',T.ROCK))]+[(4,'soil, 8 deg down',T.SOIL,-math.tan(math.radians(8))),(3,'soil, 8 deg down',T.SOIL,-math.tan(math.radians(8)))]:
    pr,tv=prof(tier,br,25,sl); n=len(pr); L=pr[-1][2]
    print('T%d %s %.0f bh %d ticks, touch %.0f u/s'%(tier,nm,L,n,pr[0][0]))
    for bud,bn in ((.03,'reduced'),(.045,'normal')):
        for who,P1,D in (('large',.17,.2),('even',.14,.12)):
            z=run(pr,P1,bud,D); st=next(i for i,r in enumerate(z) if r[0]>.102); full=next(i for i,r in enumerate(z) if r[0]>P1*.98)
            at=lambda v:next((i for i,r in enumerate(pr) if r[0]<v),n-1)
            print('   %-8s%-6s in from %d (%.1f bh, %.2f s left) there %d (%.1f bh, %.2f s left) | px at 2300/1400/600/stop %s | worst %.4f'%(bn,who,st,L-pr[min(st,n-1)][2],(n-st)/60,full,L-pr[min(full,n-1)][2],(n-full)/60,[round(720*z[k][0]) for k in (at(2300),at(1400),at(600),n-1)],max(r[1] for r in z[st:])))
for tier,gap in ((1,13),(2,21),(3,26)):
    z=1280/(gap*75+450)*(1-.06*(tier-1)); print('one view at tier',tier,'gap',gap,'body px',round(75*z),'width bh',round(1280/z/75,1))
