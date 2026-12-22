"""When the split opens in a slide, by the distance rule alone (split_rig._update_split), and the picture at the lengths Combat measured. No Godot, no runs.
A launch of 4,000 units a second or more opens it at once instead (LAUNCH_MIN_SPEED). From the repo root: python docs/camera/runs/slide-framing/split_sums.py"""
import sys; sys.argv=['x']
WH=0.4
exec(open('docs/camera/runs/slide-framing/slide_sums.py').read().split("for tier,nm,br,sl in")[0])
def fit(tier,L):
    lo,hi=0.2,4.0
    for _ in range(50):
        m=(lo+hi)/2
        if prof(tier,m)[0][-1][2]>L: lo=m
        else: hi=m
    return prof(tier,(lo+hi)/2)
def r_at(gap,t): return 75*(1280/(gap*75+450))*(1-.06*(t-1))/720
for t,Ls in ((1,(14,)),(2,(20,22,24,26)),(3,(36,40)),(4,(57,))):
  for L in Ls:
    pr,tv=fit(t,L); s=0; below=0; opened=None; why=''
    for i in range(len(pr)+60):
        dx=pr[i][1] if i<len(pr) else 0; gap=(pr[min(i,len(pr)-1)][2])+0.5
        s+=(dx*4500-s)*(1-math.exp(-(1/60)/.15)); r=r_at(gap,t)
        look=s>1500 and r>=.055 and r_at(gap+s*.35/75,t)<.055
        below=below+1/60 if (r<.055 or look) else 0
        dw=.25+(WH if s>500 and r>.032 and not look else 0)
        if opened is None and below>=dw: opened=i; why='look-ahead' if look else 'line'; og=gap
    z=run(pr,.17,.03,.2); n=len(pr); st=next(i for i,q in enumerate(z) if q[0]>.102); full=next(i for i,q in enumerate(z) if q[0]>.17*.98); at=lambda v:next(i for i,q in enumerate(pr) if q[0]<v)
    print('T%d %d bh, %d ticks, after one tick %.0f | by distance opens tick %s (%s, %.1f bh) | in from %d, there %d, %.2f s before stop | px at 900 %d, 400 %d'%(t,L,n,math.hypot(pr[0][0]*tv,pr[0][0]*math.tan(math.radians(25))),opened,why,og if opened else 0,st,full,(n-full)/60,720*z[at(900)][0],720*z[at(400)][0]))
print("launch speed at full power, by the angle thrown below level (travel factor included, as f.vx has it); the split opens at once from 4,000")
for t in (1,2,3,4):
    U=g.U*math.sqrt(g.energy(t)); print("T%d"%t,[(d,round(math.hypot(U*math.cos(math.radians(d))*g.trav(math.cos(math.radians(d)),-math.sin(math.radians(d))),U*math.sin(math.radians(d))))) for d in (20,25,30,35)])
