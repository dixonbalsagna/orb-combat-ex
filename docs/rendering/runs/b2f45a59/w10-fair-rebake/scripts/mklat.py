# Latency probe variants (scratch only): tf-baseL.gd and tf-fixL.gd: for each store record (crater, scorch, trench) the frames from its ask until every
# tile it reached has stored a job begun at or after its ask (or the mark is still waiting at the match's end)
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
for name in ["base", "fix"]:
    s = rd(W + "/var/tf-%s.gd" % name)
    s = sub(s, "var rebakes: int = 0 ", VARS + "var rebakes: int = 0 ")
    # every job's begin frame
    s = sub(s, "\t_job_key = k\n\t_job_at = 0\n", "\t_job_key = k\n\t_job_at = 0\n\t_job_begun = _frame   # probe\n")
    # the store: before the key is cleared
    s = sub(s, "\tif _keys[slot] >= 0:\n\t\t_layer.erase(_keys[slot])\n", STORE + "\tif _keys[slot] >= 0:\n\t\t_layer.erase(_keys[slot])\n")
    # each record's mark, and the tiles it reaches
    s = sub(s, "\t\tvar a0: Vector3 = (pts[0] as Vector3).normalized()\n",
            "\t\tvar lm: Dictionary = {\"k\": kd, \"f\": _frame, \"t\": int(_S.tick), \"pend\": {}, \"lat\": -1}   # probe\n\t\tlat_marks.append(lm)\n\t\tvar a0: Vector3 = (pts[0] as Vector3).normalized()\n")
    if name == "base":
        s = sub(s, "\t\t\t\t\t\tif _layer.has(k) and not _rebake_set.has(k):\n",
                "\t\t\t\t\t\tif _layer.has(k):\n\t\t\t\t\t\t\tlm.pend[k] = true   # probe\n\t\t\t\t\t\tif _layer.has(k) and not _rebake_set.has(k):\n")
    else:
        s = sub(s, "\t\t\t\t\t\tif _layer.has(k) and not got.has(k):\n\t\t\t\t\t\t\tgot[k] = true\n",
                "\t\t\t\t\t\tif _layer.has(k) and not got.has(k):\n\t\t\t\t\t\t\tgot[k] = true\n\t\t\t\t\t\t\tlm.pend[k] = true   # probe\n")
        s = sub(s, "\"recs\": _job_recs, \"jw\": _job_wet, \"band\": _job_band, \"marks\": _job_marks}\n",
                "\"recs\": _job_recs, \"jw\": _job_wet, \"band\": _job_band, \"marks\": _job_marks, \"begun\": _job_begun}\n")
        s = sub(s, "\t_job_marks = bool(_held[\"marks\"])\n", "\t_job_marks = bool(_held[\"marks\"])\n\t_job_begun = int(_held[\"begun\"])\n")
    wr(W + "/var/tf-%sL.gd" % name, s)
fc = rd(W + "/pr/render/tools/feet_check.gd")
fc = sub(fc, '''			if "v_parts" in q:
''', '''			if "lat_marks" in q:
				for kd in [0, 2, 3]:
					var ls: Array = []
					var waiting: int = 0
					var none: int = 0
					for m in q.lat_marks:
						if int(m.k) != kd:
							continue
						if (m.pend as Dictionary).is_empty() and int(m.lat) < 0:
							none += 1   # reached no stored tile
						elif int(m.lat) < 0:
							waiting += 1
						else:
							ls.append(int(m.lat))
					ls.sort()
					var sm: float = 0.0
					for lv in ls:
						sm += float(lv)
					if not ls.is_empty() or waiting > 0:
						print("    marks %s: %d shown, frames to show: mean %.1f, p50 %d, p95 %d, max %d; %d still waiting at the end, %d on no stored tile" % [["crater", "", "scorch", "trench"][kd], ls.size(), sm / float(maxi(ls.size(), 1)), ls[ls.size() / 2] if not ls.is_empty() else -1, ls[ls.size() * 95 / 100] if not ls.is_empty() else -1, ls[-1] if not ls.is_empty() else -1, waiting, none])
				var slow: Array = q.lat_marks.filter(func(m): return int(m.k) != 0 and int(m.lat) >= 0)
				slow.sort_custom(func(a, b): return int(a.lat) > int(b.lat))
				for m in slow.slice(0, 6):
					print("      slowest: %s at tick %d (frame %d): %d frames" % [["crater", "", "scorch", "trench"][int(m.k)], int(m.t), int(m.f), int(m.lat)])
			if "v_parts" in q:
''')
wr(W + "/pr/render/tools/feet_check.gd", fc)
print("lat variants made")
