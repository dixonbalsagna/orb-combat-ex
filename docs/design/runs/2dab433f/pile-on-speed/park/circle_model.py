# Model of a pack body circling a still player (sim/director/horde.gd aiInput + sim/core/kick.gd move). Not the game: a paper check.
import math
DT=1/60; BH=75.0; SP=3500.0
K=1-0.0008**DT
def run(sm, phase=0.0, secs=10.0, my_on=True):
    x=225*math.sin(phase); y=150*math.cos(phase); vx=vy=0.0
    kt=0; turn=0; speeds=[]; rev=0; lastsx=0; plants=0
    n=int(secs/DT)
    for t in range(n):
        T=t*DT
        ph=T*1.5+phase
        cx=225*math.sin(ph)-x; cy=150*math.cos(ph)-y
        mx=(1 if cx>0 else -1)*sm if abs(cx)>20 else 0.0
        my=(1 if cy>0 else -1)*sm if (abs(cy)>20 and my_on) else 0.0
        flying=math.hypot(mx,my)>0.5
        if turn==0 and flying and mx*vx<0 and abs(mx)>0.5 and abs(vx)>0.5*SP:
            turn=8; kt=0; plants+=1
        if turn>0:
            turn-=1
            if turn>=3: vx*=0.55
            else:
                if turn==2: vy=180
                vx=0
            vy+= (my*SP*0.85-vy)*K
            if turn==0 and flying: kt=1
        else:
            if kt==0 and flying and math.hypot(vx,vy)<0.5*SP: kt=1
            if kt>0 and not flying: kt=0
            if kt==0:
                vx+=(mx*SP-vx)*K; vy+=(my*SP*0.85-vy)*K
            else:
                share=0.8+0.2*(kt-1)/8 if kt<=8 else 1.0
                vx=mx*SP*share; vy=my*SP*0.85*share
                kt+=1
                if kt>9: kt=0
        x+=vx*DT; y+=vy*DT
        s=math.hypot(vx,vy); speeds.append(s)
        sx=(vx>50)-(vx<-50)
        if sx!=0 and lastsx!=0 and sx!=lastsx: rev+=1
        if sx!=0: lastsx=sx
    sp=sorted(speeds)
    return dict(sm=sm, mean_bh=sum(speeds)/len(speeds)/BH, p90_bh=sp[int(.9*len(sp))]/BH, max_bh=sp[-1]/BH, rev_per_s=rev/secs, plants_per_s=plants/secs)
pt=225*1.5/BH
print("circle point's own speed, at most: %.1f bh/s (%.0f u/s)"%(pt,pt*BH))
for sm in (1.0,0.8,0.7,0.5,0.4,0.3,0.2):
    r=run(sm); print({k:(round(v,2) if isinstance(v,float) else v) for k,v in r.items()})

print("--- 0.35 and 0.3 circling, several phases")
for sm in (0.35,0.3,0.25):
    rs=[run(sm,phase=p) for p in (0.0,2.1,4.2)]
    print(sm, [round(r['mean_bh'],1) for r in rs], [round(r['p90_bh'],1) for r in rs], [round(r['rev_per_s'],1) for r in rs])

def stepin(sm, d0, wind, reach_bh=1.5, v0=0.0):
    # straight-line close at stick sm (no kick when sm*sqrt2<=0.5), from d0 units, still player; stops stepping inside 0.6 reach
    d=d0; v=v0
    for t in range(wind):
        tgt = sm*SP if d>reach_bh*BH*0.6 else 0.0
        if sm*math.sqrt(2)>0.5 and tgt>0 and v<0.5*SP:
            v=tgt*0.8
        else:
            v+=(tgt-v)*K
        d-=v*DT
    return d<=reach_bh*BH, round(d/BH,2)
print("--- step-in: lands in reach by the due tick? (fodder 14, bruiser 18, behind 20)")
for sm in (0.8,0.7,0.35,0.3,0.25):
    row=[]
    for d0bh in (2.0,2.5,3.0,3.6):
        row.append((d0bh, stepin(sm,d0bh*BH,14), stepin(sm,d0bh*BH,18)))
    print(sm, row)
