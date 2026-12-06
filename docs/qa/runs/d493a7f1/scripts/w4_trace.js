const fs=require('fs');
const [src,out]=process.argv.slice(2);
let t=fs.readFileSync(src,'utf8');
const a='_ps.fadeSpell[i] = float(_ps.fadeSpell[i]) - d\n';
if(t.split(a).length!==2) throw new Error('anchor');
t=t.replace(a,a+'\t\t\t\tvar _fx: Array = []\n\t\t\t\tfor e2 in S.out.fx:\n\t\t\t\t\t_fx.append(str(e2.type) + ":" + str(e2.kind) + ":" + str(e2.text) + ":" + str(e2.actor))\n\t\t\t\tprint("FADE tick=%d T=%.2f f=%d d=%.1f wear=%s ko=%s fx=%s" % [S.tick if "tick" in S else -1, float(S.T), i, d, str(S.fighters[i].wear), str(S.game.ko), str(_fx)])\n');
fs.writeFileSync(out,t);
