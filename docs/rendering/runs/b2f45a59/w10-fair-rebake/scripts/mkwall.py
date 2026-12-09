# timing variants (scratch): main (base) and the fix, each with the marks' ask timed; the fix also with its order's own time (waits, pick/hold, part merge)
import io
W = r"C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
def rd(p): return io.open(p, encoding='utf-8', newline='').read()
def wr(p, s): io.open(p, 'w', encoding='utf-8', newline='').write(s)
def sub(s, old, new):
    assert s.count(old) == 1, (old[:70], s.count(old)); return s.replace(old, new)
VARS = "var sched_us: int = 0   # probe\nvar sched_max: int = 0   # probe\nvar _sched_this: int = 0   # probe\nvar ask_us: int = 0   # probe\nvar ask_max: int = 0   # probe\n"
def common(s):
    s = sub(s, "var _marks_n: int = 0               # the store's records read for rebakes\n", "var _marks_n: int = 0               # the store's records read for rebakes\n" + VARS)
    s = sub(s, "\tif field_world:\n\t\t_marks_ask()\n", "\t_sched_this = 0   # probe\n\tif field_world:\n\t\tvar _oa: int = Time.get_ticks_usec()   # probe\n\t\t_marks_ask()\n\t\tvar _da: int = Time.get_ticks_usec() - _oa   # probe\n\t\task_us += _da   # probe\n\t\task_max = maxi(ask_max, _da)   # probe\n")
    s = sub(s, "\t_crater_slice()\n\tfill_us = clock_us() - t0\n", "\t_crater_slice()\n\tsched_us += _sched_this   # probe\n\tsched_max = maxi(sched_max, _sched_this)   # probe\n\tfill_us = clock_us() - t0\n")
    return s
b = common(rd(W + "/base/render/core/tile_field.gd"))
wr(W + "/var/tf-baseT.gd", b)
f = common(rd(W + "/fix/render/core/tile_field.gd"))
f = sub(f, "\t\tif not _rebake.is_empty():\n\t\t\t_rebake_waits()\n", "\t\tif not _rebake.is_empty():\n\t\t\tvar _ow: int = Time.get_ticks_usec()   # probe\n\t\t\t_rebake_waits()\n\t\t\t_sched_this += Time.get_ticks_usec() - _ow   # probe\n")
f = sub(f, "\t\tif not _rebake.is_empty() and (_job_key < 0 or (not _job_due and _held.is_empty())):\n", "\t\tvar _o0: int = Time.get_ticks_usec()   # probe\n\t\tif not _rebake.is_empty() and (_job_key < 0 or (not _job_due and _held.is_empty())):\n")
f = sub(f, "\t\tif _job_key < 0 and not _held.is_empty():\n\t\t\t_resume()\n", "\t\tif _job_key < 0 and not _held.is_empty():\n\t\t\t_resume()\n\t\t_sched_this += Time.get_ticks_usec() - _o0   # probe (the pick, a hold, a begin's copy, a resume)\n")
f = sub(f, "\t\t_part_into(slot)\n", "\t\tvar _op: int = Time.get_ticks_usec()   # probe\n\t\t_part_into(slot)\n\t\t_sched_this += Time.get_ticks_usec() - _op   # probe\n")
wr(W + "/var/tf-fixT.gd", f)
fc = rd(W + "/pr2/render/tools/feet_check.gd")
if "marks asked:" not in fc:
    fc = sub(fc, '\t\t\t\tprint("    the new order\'s own time: %d us in all, the most in one frame %d us" % [q.sched_us, q.sched_max])\n',
             '\t\t\t\tprint("    the new order\'s own time: %d us in all, the most in one frame %d us" % [q.sched_us, q.sched_max])\n\t\t\tif "ask_us" in q:\n\t\t\t\tprint("    marks asked: %d us in all, the most in one frame %d us" % [q.ask_us, q.ask_max])\n')
    wr(W + "/pr2/render/tools/feet_check.gd", fc)
print("timing variants made")
