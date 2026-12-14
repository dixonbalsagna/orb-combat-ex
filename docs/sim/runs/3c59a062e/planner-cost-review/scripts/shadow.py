# shadow.py <tree>: field.gd checks itself: every held read against the keys, every kept biome against a fresh sample. Scratch only.
import sys
p=sys.argv[1]+'/sim/core/field.gd'
s=open(p,encoding='utf-8',newline='').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
r('''	asks += 1
	if _held:
		return
''','''	asks += 1
	if _held:
		shHeld += 1
		if not _shSame(S):
			shBad += 1
		return
''')
r('''static func letGo() -> void:
	_held = false
''','''static func letGo() -> void:
	if _held and not _shSame(_shS):
		shEnd += 1
	_held = false


static var shHeld: int = 0
static var shBad: int = 0
static var shEnd: int = 0
static var shHolds: int = 0
static var shTurned: int = 0
static var shNest: int = 0
static var shHits: int = 0
static var shMiss: int = 0
static var shBio: int = 0
static var shNotCur: int = 0
static var poison: bool = false
static var _shS = null
static var _shR = null
static var _shRn: int = 0
static var _shN: int = 0


static func _shSame(S) -> bool:
	var fr = S.frame
	return fr != null and fr.tx == _kp[3] and fr.ty == _kp[4] and fr.tz == _kp[5] and fr.px == _kp[0] and fr.py == _kp[1] and fr.pz == _kp[2] and fr.x0 == _kp[6] and fr.seed == _kSeed and S.storeHash == _sh and _nc == SimConst.NC and is_same(S.fieldRecs, _shR) and S.fieldRecs.size() == _shRn and S.swing.n == _shN and _stride == WorldField.bakeStride()
''')
r('''	if S.frame != null:
		_fresh(S)
		_held = true
''','''	if S.frame != null:
		if _held:
			shNest += 1
		_shS = S
		_shR = S.fieldRecs
		_shRn = S.fieldRecs.size()
		_shN = S.swing.n
		shHolds += 1
		if DirSwing._was != null:
			shTurned += 1
		if S != cur:
			shNotCur += 1
		_fresh(S)
		_held = true
''')
r('''	if x == _lx and _changes == _lc:
		return
''','''	if x == _lx and _changes == _lc:
		shHits += 1
		var F2 = WorldField.of(_planet(S.frame.seed, S.frame.gen))
		pointIn(S.frame, x)
		WorldField.sample(F2, ox, oy, oz, WorldField.bakeStride())
		if F2.ob != _lb or F2.ofine != _lf:
			shBio += 1
		_shPoison()
		return
	shMiss += 1
''')
r('''	_lb = _F.ob
	_lf = _F.ofine
''','''	_lb = _F.ob
	_lf = _F.ofine
	_shPoison()


static func _shPoison() -> void:
	if poison:
		ox = NAN
		oy = NAN
		oz = NAN
		_F.oh = NAN
		_F.ob = 3
		_F.ofine = 3
''')
open(p,'w',encoding='utf-8',newline='').write(s)
