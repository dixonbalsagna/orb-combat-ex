# The cost probes after mkwall.py (scratch; Rendering, w10-fair-rebake), as run on 2026-12-09: run once, in this order, after mkwall.py.
#  1. tf-baseT / tf-fixT: + the reseat walk's time, the stores' time and count            (q-wall3.sh)
#  2. tf-baseT2 / tf-fixT2: + the node loops' real time (stores out), walks begun, items checked   (q-cost2.sh)
#  3. tf-baseT3 / tf-fixT3: + node time split by job kind (rebakes, new tiles)              (q-cost3.sh, q-cost4.sh)
#  4. the probe tree's feet_check: the prints for all of these, and --wallclock (the fill on the wall clock: play's least slice on a slow frame)
import io
W = r"C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
def rd(p): return io.open(p, encoding='utf-8', newline='').read()
def wr(p, s): io.open(p, 'w', encoding='utf-8', newline='').write(s)
def sub(s, old, new):
    assert s.count(old) == 1, (old[:70], s.count(old)); return s.replace(old, new)

# 1
for v in ["baseT", "fixT"]:
    s = rd(W + "/var/tf-%s.gd" % v)
    s = sub(s, "var ask_max: int = 0   # probe\n", "var ask_max: int = 0   # probe\nvar cs_us: int = 0   # probe: the reseat walk\nvar store_us: int = 0   # probe: the stores\nvar stores: int = 0   # probe\n")
    s = sub(s, "\t_crater_slice()\n\tsched_us += _sched_this   # probe\n", "\tvar _oc: int = Time.get_ticks_usec()   # probe\n\t_crater_slice()\n\tcs_us += Time.get_ticks_usec() - _oc   # probe\n\tsched_us += _sched_this   # probe\n")
    s = sub(s, "\t_store()\n\treturn true\n", "\tvar _os: int = Time.get_ticks_usec()   # probe\n\t_store()\n\tstore_us += Time.get_ticks_usec() - _os   # probe\n\tstores += 1   # probe\n\treturn true\n")
    wr(W + "/var/tf-%s.gd" % v, s)

# 2
for v in ["baseT", "fixT"]:
    s = rd(W + "/var/tf-%s.gd" % v)
    s = sub(s, "var stores: int = 0   # probe\n", "var stores: int = 0   # probe\nvar job_us: int = 0   # probe: the node loops' real time (stores out)\nvar walks: int = 0   # probe: reseat walks begun\nvar walked: int = 0   # probe: items checked\n")
    s = sub(s, "\t\tif not _fill_job(t0, budget_us):\n\t\t\tbreak\n", "\t\tvar _oj: int = Time.get_ticks_usec()   # probe\n\t\tvar _sb: int = store_us\n\t\tvar _fj: bool = _fill_job(t0, budget_us)\n\t\tjob_us += Time.get_ticks_usec() - _oj - (store_us - _sb)   # probe\n\t\tif not _fj:\n\t\t\tbreak\n")
    s = sub(s, "\t\t_reseat_due = false\n\t\t_crater_k = 0\n", "\t\t_reseat_due = false\n\t\t_crater_k = 0\n\t\twalks += 1   # probe\n")
    s = sub(s, "\t\tvar e: Array = _standing[_crater_k]\n\t\t_crater_k += 1\n", "\t\tvar e: Array = _standing[_crater_k]\n\t\t_crater_k += 1\n\t\twalked += 1   # probe\n")
    wr(W + "/var/tf-%s2.gd" % v, s)

# 3
for v in ["baseT2", "fixT2"]:
    s = rd(W + "/var/tf-%s.gd" % v)
    s = sub(s, "var walked: int = 0   # probe: items checked\n", "var walked: int = 0   # probe: items checked\nvar rb_us: int = 0   # probe: node time in rebake jobs\nvar rb_n: int = 0\nvar nw_us: int = 0   # probe: node time in new tiles' jobs\nvar nw_n: int = 0\nvar _job_rb: bool = false\nvar _last_rb: bool = false\n")
    s = sub(s, "\t_job_key = k\n\t_job_at = 0\n", "\t_job_key = k\n\t_job_at = 0\n\t_job_rb = _layer.has(k)   # probe\n")
    s = sub(s, "\t\tjob_us += Time.get_ticks_usec() - _oj - (store_us - _sb)   # probe\n",
            "\t\tvar _dj: int = Time.get_ticks_usec() - _oj - (store_us - _sb)   # probe\n\t\tjob_us += _dj\n\t\tif _job_rb or (_job_key < 0 and _last_rb):\n\t\t\trb_us += _dj\n\t\telse:\n\t\t\tnw_us += _dj\n")
    s = sub(s, "\t\t_job_at += 1\n\t\tspend(RenderLook.TILE_STEADY_NODE_US)\n", "\t\t_job_at += 1\n\t\tif _job_rb:\n\t\t\trb_n += 1\n\t\telse:\n\t\t\tnw_n += 1\n\t\tspend(RenderLook.TILE_STEADY_NODE_US)\n")
    s = sub(s, "\tvar _os: int = Time.get_ticks_usec()   # probe\n\t_store()\n", "\tvar _os: int = Time.get_ticks_usec()   # probe\n\t_last_rb = _job_rb\n\t_store()\n")
    if v == "fixT2":   # a job set aside keeps its kind
        s = sub(s, "\"dirty\": _job_dirty, \"dat\": _job_dirty_at}\n", "\"dirty\": _job_dirty, \"dat\": _job_dirty_at, \"rb\": _job_rb}\n")
        s = sub(s, "\t_job_dirty_at = int(_held[\"dat\"])\n", "\t_job_dirty_at = int(_held[\"dat\"])\n\t_job_rb = bool(_held[\"rb\"])   # probe\n")
    wr(W + "/var/tf-%s3.gd" % v.replace("T2", "T"), s)

# 4: the probe tree's feet_check (mkwall.py added the sched, nodes-read and ask prints)
fc = rd(W + "/pr2/render/tools/feet_check.gd")
fc = sub(fc, '\t\t\tif "ask_us" in q:\n', '\t\t\tif "rb_us" in q:\n\t\t\t\tprint("    node time: rebakes %d us for %d nodes (%.2f us a node); new tiles %d us for %d nodes (%.2f us a node)" % [q.rb_us, q.rb_n, float(q.rb_us) / maxf(1.0, float(q.rb_n)), q.nw_us, q.nw_n, float(q.nw_us) / maxf(1.0, float(q.nw_n))])\n'
         '\t\t\tif "job_us" in q:\n\t\t\t\tprint("    node loops: %d us in all; reseat walks begun %d, items checked %d" % [q.job_us, q.walks, q.walked])\n'
         '\t\t\tif "cs_us" in q:\n\t\t\t\tprint("    reseat walk: %d us in all; stores: %d, %d us in all" % [q.cs_us, q.stores, q.store_us])\n\t\t\tif "ask_us" in q:\n')
fc = sub(fc, 'var SLOW: bool = false', 'var WALL: bool = false   # probe: --wallclock: the fill on the wall clock (play: its least slice on a slow frame, no frame room)\nvar SLOW: bool = false')
fc = sub(fc, '\t\telif a == "--slow":\n', '\t\telif a == "--wallclock":\n\t\t\tWALL = true\n\t\telif a == "--slow":\n')
fc = sub(fc, '\tRenderTileField.steady_fill = true   # the fill on the work clock', '\tRenderTileField.steady_fill = not WALL   # the fill on the work clock')
wr(W + "/pr2/render/tools/feet_check.gd", fc)
print("cost probes made")
