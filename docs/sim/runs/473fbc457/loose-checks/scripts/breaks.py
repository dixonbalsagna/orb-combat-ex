# breaks.py <tree> <name|none>: puts field.gd and fighter.gd back as clean, then plants one break
import sys,shutil,os
t,n=sys.argv[1],sys.argv[2]
F=t+'/sim/core/field.gd'; G=t+'/sim/core/fighter.gd'
for p in (F,G):
    if not os.path.exists(p+'.clean'): shutil.copy(p,p+'.clean')
    shutil.copy(p+'.clean',p)
B={'ceil_low':(F,'	return maxf(hi + rise + _marksOver(S, c0, n), WorldWater.SEA_LEVEL)\n','	return maxf(hi + rise + _marksOver(S, c0, n) - 1500.0, WorldWater.SEA_LEVEL)\n'),
 'ceil_norims':(F,'			_rise[key] = float(_rise.get(key, 0.0)) + hr\n','			_rise[key] = 0.0\n'),
 'ceil_speaks':(F,'	var flat: bool = WorldCraters.globeFlatten() and not ceilFlatOff\n','	var flat: bool = false\n'),
 'ceil_lies':(F,'static func planetCeilAt(S: SimState, col_: int) -> float:\n	if S.frame == null or S.depthOn:\n		return INF\n','static func planetCeilAt(S: SimState, col_: int) -> float:\n	if S.frame == null or S.depthOn:\n		return INF\n	if S.fighters.size() > 0 and _ctF == _F and _ctK >= 6 * _ctN * _ctN:\n		return -1.0e6\n'),
 'loop_noground':(G,'	y = SimMathx.jclamp(y, floorFor(S, f, x, f.z), SimConst.CEILING)\n	return PackedFloat64Array([x, y])\n','	return PackedFloat64Array([x, y])\n'),
 'loop_nofloor':(G,'	var n: int = maxi(ticks, maxi(minTicks, int(ceil((way + round_) / maxf(maxStep, 1.0)))))\n','	var n: int = maxi(ticks, minTicks)\n')}
if n!='none':
    p,a,b=B[n]; s=open(p,newline='').read(); assert s.count(a)==1,(n,s.count(a)); open(p,'w',newline='').write(s.replace(a,b))
print('planted',n)
