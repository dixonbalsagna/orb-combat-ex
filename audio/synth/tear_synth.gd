class_name TearSynth
extends RefCounted
## The long tear's beds (docs/audio/ground-breaks.md §9): a loop of low noise with a little grit, with no seam. The noise is
## rendered `fold` seconds longer than the loop, and that extra is cross-faded into the end, so the last sample runs into the first.
## Recipe (data/tear_cues.json `sounds`, ids tear.bed.*): rate, seconds (the loop), fold, drive, peak_db, layers:
##   rumble  noise through a low-pass at `lp` twice, at `gain`, optionally wobbled (`wobble` 0..1 at `wobble_hz`)
##   grains  ImpactSynth's scatter of damped rings, all through the loop: rate0, f [lo, hi], t60, gain


static func render(recipe: Dictionary, bank_seed: int, id: String) -> PackedFloat32Array:
	return AudioSlice.run_sync(Callable(TearSynth, "render_a"), [recipe, bank_seed, id])


static func render_a(recipe: Dictionary, bank_seed: int, id: String) -> PackedFloat32Array:
	var rate: int = int(recipe.get("rate", 24000))
	var n: int = int(float(recipe.get("seconds", 1.3)) * float(rate))
	var x: int = int(float(recipe.get("fold", 0.2)) * float(rate))
	var sd: int = SimRng.deriveSeed(bank_seed, "audio.bank." + id)
	var raw := PackedFloat32Array()
	raw.resize(n + x)
	var k: int = 0
	for L in recipe.layers:
		if AudioSlice.due():
			await AudioSlice.next_frame()
		var ls: int = SimRng.deriveSeed(sd, "layer" + str(k))
		var buf: PackedFloat32Array
		if String(L.type) == "grains":
			var P: Dictionary = L.duplicate()
			P["len"] = float(n + x) / float(rate)
			P["tau"] = 99.0      # as many at the end as at the start
			P["click"] = 0.0
			buf = await ImpactSynth._grains_a(P, rate, ls)
		else:
			buf = await AudioDspA.noise(n + x, ls)
			var lp: float = float(L.lp)
			await AudioDspA.filter(buf, "lp", lp, lp, 0.0, 0.7, rate)
			await AudioDspA.filter(buf, "lp", lp, lp, 0.0, 0.7, rate)
			var wob: float = float(L.get("wobble", 0.0))
			if wob > 0.0:
				# a whole number of wobbles in the loop, so it meets itself
				var turns: float = maxf(1.0, roundf(float(L.get("wobble_hz", 7.0)) * float(n) / float(rate)))
				var w: float = TAU * turns / float(n)
				for i in range(buf.size()):
					buf[i] *= 1.0 + wob * sin(w * float(i))
		await AudioDspA.normalize(buf, 1.0)
		var g: float = float(L.get("gain", 1.0))
		for i in range(mini(raw.size(), buf.size())):
			raw[i] += buf[i] * g
		k += 1
	# fold: the loop starts `x` in, and its last `x` samples turn into the ones that came just before that start
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		out[i] = raw[i + x]
	for i in range(x):
		var a: float = float(i) / float(x)
		out[n - x + i] = out[n - x + i] * sqrt(1.0 - a) + raw[i] * sqrt(a)
	await AudioDspA.saturate(out, float(recipe.get("drive", 0.0)))
	await AudioDspA.normalize(out, AudioDsp.db_to_lin(float(recipe.get("peak_db", -6.0))))
	return out
