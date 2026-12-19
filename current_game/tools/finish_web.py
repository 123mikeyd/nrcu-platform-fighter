"""Inline title and quick duel; version the offline shell separately from game assets."""
from pathlib import Path
import sys,hashlib,json,re,base64
src=Path(__file__).resolve().parents[1]/'web'
export,dst=map(Path,sys.argv[1:3])
def embed(name): return base64.b64encode((src/name).read_bytes()).decode()
page=(src/'arcade.html').read_text().replace('TITLEFONT',embed('title.woff2')).replace('ARTWORK',embed('sunset.webp')).replace('/*SOUND*/',(src/'sound.js').read_text()).replace('/*DUEL*/',(src/'duel.js').read_text())
page=page.replace('</html>','<!-- '+(src/'OFL.txt').read_text().replace('--','—')+' --></html>')
if len(sys.argv)>3:
    quick=page.replace('/*FULL*/',"by('play').hidden=true;by('quick').querySelector('small').textContent='Instant · CPU or local two-player';by('status').hidden=true;")
    Path(sys.argv[3]).write_text(quick)
    if not (dst/'manifest.json').exists():sys.exit(0)
match=re.search(r'const config=(.*?);',(export/'index.html').read_text())
if not match: raise ValueError('Missing export configuration')
loader='const files='+ (dst/'manifest.json').read_text()+',config='+match[1]+';'+(src/'loader.js').read_text()
t=page.replace('<!--ENGINE-->','<script src="index.js"></script>').replace('/*FULL*/',loader)
(dst/'index.html').write_text(t)
paths=sorted([p.name for p in dst.glob('index*') if p.suffix in ['.html','.png','.js']])
version=hashlib.sha256(b''.join((dst/p).read_bytes() for p in paths)).hexdigest()
(dst/'sw.js').write_text((src/'sw.js').read_text().replace('VERSION_KEY',version).replace('UI_PATHS',json.dumps(paths)))
