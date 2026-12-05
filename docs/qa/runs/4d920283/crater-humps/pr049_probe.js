const fs=require('fs');const p=process.argv[2];
const base=fs.readFileSync(p+'/sim/world/tools/crater_flatten_check.gd','utf8').split('\r\n').join('\n');
const asis=fs.readFileSync(p+'/sim/world/tools/crater_flatten_asis.gd','utf8').split('\r\n').join('\n');
const cut=s=>s.slice(0,s.indexOf('func _init() -> void:'));
const tail=s=>s.slice(s.indexOf('func _init() -> void:')).replace(/^func _init\(\) -> void:[\s\S]*?(?=^func |(?![\s\S]))/m,'');
const init=(body)=>'func _init() -> void:\n\tWorldCraters.setGlobe(-2080.0, 960.0, 1.25, 0, true)\n\tprint("PR data flatten on load: ", WorldCraters.globeFlatten())\n'+body+'\tquit(0)\n\n\n';
fs.writeFileSync(p+'/sim/world/tools/pr049_forced.gd', cut(base)+init('\tfor x in [20200.0, 87200.0]:\n\t\tvar r: Dictionary = _measure(x)\n\t\tprint("PR forced x=%.0f off humps %d dev %.1f | on humps %d dev %.1f" % [x, r[false].humps, r[false].dev, r[true].humps, r[true].dev])\n')+tail(base));
fs.writeFileSync(p+'/sim/world/tools/pr049_data.gd', cut(asis)+init('\tfor x in [20200.0, 87200.0]:\n\t\tvar r: Dictionary = _measure(x)\n\t\tprint("PR as shipped x=%.0f humps %d dev %.1f (flatten read %s)" % [x, r[true].humps, r[true].dev, str(WorldCraters.globeFlatten())])\n')+tail(asis));
console.log('ok');
