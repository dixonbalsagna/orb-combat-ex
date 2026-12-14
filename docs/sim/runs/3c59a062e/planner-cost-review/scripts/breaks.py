# brk.py <tree> <name|none>: puts field.gd and launch.gd back as they were, then plants one break
import sys,shutil,os
t,n=sys.argv[1],sys.argv[2]
F=t+'/sim/core/field.gd'; L=t+'/sim/director/launch.gd'
for p in (F,L):
    if not os.path.exists(p+'.clean'): shutil.copy(p,p+'.clean')
    shutil.copy(p+'.clean',p)
B={'bio_nokey':(F,'	if x == _lx and _changes == _lc:\n','	if x == _lx:\n'),
 'bio_nofresh':(F,'static func _biomes(S: SimState, x: float) -> void:\n	_fresh(S)\n','static func _biomes(S: SimState, x: float) -> void:\n	if _F == null:\n		_fresh(S)\n'),
 'bio_fine':(F,'	_lf = _F.ofine\n','	_lf = _F.ob\n'),
 'hold_nofresh':(F,'	if S.frame != null:\n		_fresh(S)\n		_held = true\n','	if S.frame != null:\n		_held = true\n'),
 'hold_kept':(F,'	_far = 0\n	_held = false\n','	_far = 0\n'),
 'hold_nolet':(F,'static func letGo() -> void:\n	_held = false\n','static func letGo() -> void:\n	pass\n'),
 'hold_open':(F,"	_held = false   # one left open (a plan that broke off) is another reader's: its memos aren't taken for this state's\n",''),
 'ceil_far':(F,'	while c <= c0 + n:\n','	while c < c0 + n:\n'),
 'ceil_wet':(F,'			wet = maxf(wet, _w0[cw])\n','			wet = maxf(wet, 0.0)\n'),
 'ceil_marks':(F,'	return maxf(hi + wet + _marksOver(S, c0, n), WorldWater.SEA_LEVEL)\n','	return maxf(hi + wet, WorldWater.SEA_LEVEL)\n'),
 'ceil_start':(F,'static func _ceilRead(S: SimState, col_: int, cols: int = 0) -> float:\n	_fresh(S)\n','static func _ceilRead(S: SimState, col_: int, cols: int = 0) -> float:\n	_fresh(S)\n	col_ += cols\n')}
if n!='none':
    p,a,b=B[n]; s=open(p,newline='').read(); assert s.count(a)==1,(n,s.count(a)); open(p,'w',newline='').write(s.replace(a,b))
print('planted',n)
