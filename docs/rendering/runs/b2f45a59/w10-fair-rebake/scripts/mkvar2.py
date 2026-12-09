# Probe variants on the current fix (scratch only): tf-fix, tf-ver (part against whole, every part), tf-dbg (tf-ver plus a line per mismatch)
import io
W = r"C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
def rd(p): return io.open(p, encoding='utf-8', newline='').read()
def wr(p, s): io.open(p, 'w', encoding='utf-8', newline='').write(s)
def sub(s, old, new):
    assert s.count(old) == 1, (old[:70], s.count(old)); return s.replace(old, new)
fx = rd(W + "/fix/render/core/tile_field.gd")
wr(W + "/var/tf-fix.gd", fx)
v = sub(fx, "var rebake_late_most: int = 0       # ... and past its due\n",
 "var rebake_late_most: int = 0       # ... and past its due\n"
 "var v_parts: int = 0   # probe: parts checked against the whole tile read again\nvar v_skip: int = 0\nvar v_bad_h: int = 0\nvar v_bad_id: int = 0\nvar v_bad_wet: int = 0\nvar v_bad_flag: int = 0\nvar v_dh: float = 0.0\nvar v_nodes_out: int = 0\nvar _vstore_n: int = -1\nvar _dbg_n: int = 0\n")
exec(rd(W + "/ver_edits.part").split('wr(W + "/var/tf-ver.gd", v)')[0])
wr(W + "/var/tf-ver.gd", v)
d = sub(v, "\t\t\tif dh > 0.001:\n\t\t\t\tv_bad_h += 1\n", '''			if dh > 0.001:
				v_bad_h += 1
				if _dbg_n < 30:
					_dbg_n += 1
					var nd: Vector3 = node_dir(f, n, i, j, a - 1, b - 1)
					var near: Array = []
					for ri in range(int(_S.storeN)):
						var o: int = ri * WorldStore.STRIDE
						var kd: int = int(_S.store[o])
						var p0 := Vector3(_S.store[o + 1], _S.store[o + 2], _S.store[o + 3]).normalized()
						var dd: float = acos(clampf(p0.dot(nd), -1.0, 1.0)) * R
						var rch: float = float(_S.store[o + 4])
						if kd == WorldStore.KIND_CRATER:
							rch = 2.0 * rch
						elif kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_CRACK:
							var p1 := Vector3(_S.store[o + 4], _S.store[o + 5], _S.store[o + 6]).normalized()
							dd = minf(dd, acos(clampf(p1.dot(nd), -1.0, 1.0)) * R)
							rch = float(_S.store[o + 8])
						if dd < 3000.0:
							near.append("%d#%d d%.0f r%.0f lip%.1f sup%d" % [kd, ri, dd, rch, float(_S.store[o + WorldStore.O_LIP]), int(_S.store[o + WorldStore.O_SUP])])
					print("MISMATCH frame %d L%d key %d rect %s node (%d,%d) dh %.2f kept %.2f now %.2f store %d | near: %s" % [_frame, L, _job_key, str(_job_rect), a, b, dh, _job_h[q], float(r[0]), int(_S.storeN), ", ".join(PackedStringArray(near))])
''')
wr(W + "/var/tf-dbg.gd", d)
print("variants made", len(fx), len(v), len(d))
