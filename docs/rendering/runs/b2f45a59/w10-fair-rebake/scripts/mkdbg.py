# the debug variant's extra lines (scratch): the store's parts, the craters there, the tile's asks and stores
import io
W = r"C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
p = W + "/var/tf-dbg.gd"
s = io.open(p, encoding='utf-8', newline='').read()
def sub(old, new):
    global s
    assert s.count(old) == 1, old[:60]
    s = s.replace(old, new)
old = '\t\t\t\t\tprint("MISMATCH frame %d L%d key %d rect %s node (%d,%d) dh %.2f kept %.2f now %.2f store %d | near: %s" % [_frame, L, _job_key, str(_job_rect), a, b, dh, _job_h[q], float(r[0]), int(_S.storeN), ", ".join(PackedStringArray(near))])\n'
sub(old, ('\t\t\t\t\tvar pp: PackedFloat64Array = WorldStore.parts(_S, nd.x, nd.y, nd.z)\n'
       '\t\t\t\t\tvar cr: Array = []\n'
       '\t\t\t\t\tfor ri2 in range(int(_S.storeN)):\n'
       '\t\t\t\t\t\tvar o2: int = ri2 * WorldStore.STRIDE\n'
       '\t\t\t\t\t\tif int(_S.store[o2]) == WorldStore.KIND_CRATER:\n'
       '\t\t\t\t\t\t\tvar uu: float = (Vector3(_S.store[o2 + 1], _S.store[o2 + 2], _S.store[o2 + 3]) - nd).length() * R / float(_S.store[o2 + 4])\n'
       '\t\t\t\t\t\t\tif uu < 2.0:\n'
       '\t\t\t\t\t\t\t\tcr.append("c%d u%.2f r%.0f" % [ri2, uu, float(_S.store[o2 + 4])])\n'
       '\t\t\t\t\tprint("MISMATCH frame %d L%d n%d key %d rect %s node (%d,%d) dh %.2f kept %.2f now %.2f store %d marksnow %.2f [sum %.2f groove %.2f lip %.2f bowls %.2f lift %.2f]" % [_frame, L, n, _job_key, str(_job_rect), a, b, dh, _job_h[q], float(r[0]), int(_S.storeN), WorldStore.combine(pp[0], pp[1], pp[2], pp[4]) - pp[3], pp[0], pp[1], pp[2], pp[3], pp[4]])\n'
       '\t\t\t\t\tif _dbg_n <= 3:\n'
       '\t\t\t\t\t\tprint("  craters here %s; asks %s; stores %s | near: %s" % [str(cr), str(_asks.get(_job_key, [])), str(_stores.get(_job_key, [])), ", ".join(PackedStringArray(near))])\n'))
sub("var _dbg_n: int = 0\n", "var _dbg_n: int = 0\nvar _asks: Dictionary = {}\nvar _stores: Dictionary = {}\n")
sub("\t\t\t\t\tif _layer.has(k):\n\t\t\t\t\t\tgot[k] = true\n\t\t\t\t\t\t_ask_rebake(k, _whole() if whole else _reach_rect(k, ring))\n",
    "\t\t\t\t\tif _layer.has(k):\n\t\t\t\t\t\tgot[k] = true\n\t\t\t\t\t\t_ask_rebake(k, _whole() if whole else _reach_rect(k, ring))\n\t\t\t\t\t\t_asks[k] = _asks.get(k, []) + [\"r%d@%d%s\" % [o / WorldStore.STRIDE, _frame, str(_reach_rect(k, ring)) if not whole else \"W\"]]\n")
sub("\t\t\t\t\t\t_dirty(k, _whole() if whole else _reach_rect(k, ring))",
    "\t\t\t\t\t\t_dirty(k, _whole() if whole else _reach_rect(k, ring))\n\t\t\t\t\t\t_asks[k] = _asks.get(k, []) + [\"d%d@%d\" % [o / WorldStore.STRIDE, _frame]]")
sub("\tif _keys[slot] >= 0:\n\t\t_layer.erase(_keys[slot])\n",
    "\t_stores[_job_key] = _stores.get(_job_key, []) + [\"%d:%s\" % [_frame, \"W\" if _job_n == TEX * TEX else str(_job_rect)]]\n\tif _keys[slot] >= 0:\n\t\t_layer.erase(_keys[slot])\n")
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print("dbg ok")
