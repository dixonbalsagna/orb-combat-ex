# show-time probe on the current fix (scratch): tf-fixL.gd, as mklat.py's for main (tf-baseL.gd, unchanged): for each new store record, the frames from its ask
# until every stored tile it reached has stored a job begun at or after its ask
import io
W = r"C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
def rd(p): return io.open(p, encoding='utf-8', newline='').read()
def wr(p, s): io.open(p, 'w', encoding='utf-8', newline='').write(s)
def sub(s, old, new):
    assert s.count(old) == 1, (old[:80], s.count(old)); return s.replace(old, new)
VARS = "var lat_marks: Array = []   # probe: {k, f, t, pend, lat}\nvar _job_begun: int = -1   # probe\n"
STORE = ("\tif _job_begun >= 0:   # probe: the marks this store shows\n"
         "\t\tfor m in lat_marks:\n"
         "\t\t\tif int(m.lat) < 0 and (m.pend as Dictionary).has(_job_key) and int(m.f) <= _job_begun:\n"
         "\t\t\t\t(m.pend as Dictionary).erase(_job_key)\n"
         "\t\t\t\tif (m.pend as Dictionary).is_empty():\n"
         "\t\t\t\t\tm.lat = _frame - int(m.f)\n")
s = rd(W + "/fix/render/core/tile_field.gd")
s = sub(s, "var rebakes: int = 0 ", VARS + "var rebakes: int = 0 ")
s = sub(s, "\t_job_key = k\n\t_job_at = 0\n", "\t_job_key = k\n\t_job_at = 0\n\t_job_begun = _frame   # probe\n")
s = sub(s, "\tif _keys[slot] >= 0:\n\t\t_layer.erase(_keys[slot])\n", STORE + "\tif _keys[slot] >= 0:\n\t\t_layer.erase(_keys[slot])\n")
s = sub(s, "\tvar a0: Vector3 = (pts[0] as Vector3).normalized()\n",
        "\tvar lm = null   # probe: the new record's mark (not the one it supersedes)\n\tif o == (_marks_n - 1) * WorldStore.STRIDE:\n\t\tlm = {\"k\": kd, \"f\": _frame, \"t\": int(_S.tick), \"pend\": {}, \"lat\": -1}\n\t\tlat_marks.append(lm)\n\tvar a0: Vector3 = (pts[0] as Vector3).normalized()\n")
s = sub(s, "\t\t\t\t\tif _layer.has(k):\n\t\t\t\t\t\tgot[k] = true\n",
        "\t\t\t\t\tif _layer.has(k):\n\t\t\t\t\t\tgot[k] = true\n\t\t\t\t\t\tif lm != null:\n\t\t\t\t\t\t\tlm.pend[k] = true   # probe\n")
s = sub(s, "\"marks\": _job_marks, \"dirty\": _job_dirty, \"dat\": _job_dirty_at}\n", "\"marks\": _job_marks, \"dirty\": _job_dirty, \"dat\": _job_dirty_at, \"begun\": _job_begun}\n")
s = sub(s, "\t_job_marks = bool(_held[\"marks\"])\n", "\t_job_marks = bool(_held[\"marks\"])\n\t_job_begun = int(_held[\"begun\"])\n")
wr(W + "/var/tf-fixL.gd", s)
print("fixL made")
