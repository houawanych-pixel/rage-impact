#!/bin/bash
# Put the web build on Hova Matrix 3, which hosts it. GameTapGo and Hova Matrix link there. Use: tools/web/site.sh <path to hova-matrix-3>
set -e; cd "$(dirname "$0")/../.."; D="$1/rage-impact"; mkdir -p "$D"
bash tools/web/pack.sh; cp build/page/* "$D/"; cp tools/web/guide.js "$D/"
python3 - "$D" <<'P'
import json,sys,glob
d=sys.argv[1]; s=open(d+'/index.html').read()
s=s.replace('<!--SITE-->','<style>#back{position:fixed;z-index:3;right:12px;top:12px;font:600 13px system-ui,sans-serif;color:#eef2f0;background:#141b24cc;padding:9px 12px;text-decoration:none}</style><a id="back" href="https://houawanych-pixel.github.io/hova-matrix-3/">Hova Matrix</a><script>window.AURORA_QUIET=/^\\s*((USER )?(ERROR|WARNING)|at:|OpenGL|\\[)/;</script><script src="../aurora/aurora.js?v=1.9"></script>')
s=s.replace('<!--GUIDE-->','<script src="guide.js?v=1.0"></script><script>setInterval(()=>{const g=window.RAGE;document.getElementById("back").style.display=window.top!==window||g&&/force|versus|training|editor/.test(g.screen)?"none":""},400)</script>')
open(d+'/index.html','w').write(s)
json.dump({f:open(f).read() for f in sorted(glob.glob('systems/**/*.gd',recursive=True)+glob.glob('ui/*.gd')+glob.glob('scenes/*.gd')+glob.glob('tools/move_editor/*.gd'))},open(d+'/code.json','w'))
P
