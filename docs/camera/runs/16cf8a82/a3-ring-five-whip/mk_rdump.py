# scratch: rd_dump.gd from a tree's clip_digest.gd: per tick, the drawn cameras, mode, the rig's shot, and each fighter's screen x (share of the
# width, 0..1 is on screen) in pane 0. usage: python mk_rdump.py <tree>
import sys
t = sys.argv[1]
L = open(t + '/render/camera/tests/clip_digest.gd', encoding='utf-8').read().split('\n')
idx = [i for i, l in enumerate(L) if 'out.store_line(' in l and 'host.ticks, h])' in l]
assert len(idx) == 1, idx
ind = L[idx[0]][:len(L[idx[0]]) - len(L[idx[0]].lstrip('\t'))]
L[idx[0]] = ind + 'out.store_line(_rd(host, main, fr, label, mode))'
L.append('''

func _rd(host, main, fr, label: String, mode: String) -> String:
	var S = host.S
	var rig = main.split_rig
	var xs: Array = []
	for f in S.fighters:
		xs.append("%.2f" % (0.5 + SimWrap.sdx(fr.cam_x[0], float(f.x)) * fr.cam_z[0] / rig.vw))
	return "%s\t%s\t%d\t%s cut %s x0 %.1f y0 %.1f z0 %.4f | x1 %.1f z1 %.4f | sep %.3f e %.2f | solo %s/%s slam %d ov %s chase %d | scr %s | st %s" % [label, mode, host.ticks, fr.mode, str(fr.cut), fr.cam_x[0], fr.cam_y[0], fr.cam_z[0], fr.cam_x[1], fr.cam_z[1], fr.sep, fr.e, str(rig.solo_kind), str(rig.solo_phase), int(rig._slam_slot), str(rig.get("_ov_kind")), int(rig.chase_slot), ",".join(xs), ",".join(S.fighters.map(func(f): return String(f.state)))]
''')
open(t + '/render/camera/tests/rd_dump.gd', 'w', encoding='utf-8', newline='\n').write('\n'.join(L))
print('ok')
