"""Inline title and quick duel; version the offline shell separately from game assets."""
from pathlib import Path
import sys,hashlib,json,re,base64,shutil
src=Path(__file__).resolve().parents[1]/'web'
export,dst=map(Path,sys.argv[1:3])
def embed(name): return base64.b64encode((src/name).read_bytes()).decode()
def text(name): return (src/name).read_text(encoding='utf-8')
page=text('arcade.html').replace('TITLEFONT',embed('title.woff2')).replace('ARTWORK',embed('sunset.webp')).replace('/*SOUND*/',text('sound.js')).replace('/*DUEL*/',text('duel.js'))
page=page.replace('</html>','<!-- '+(src/'OFL.txt').read_text().replace('--','—')+' --></html>')
if len(sys.argv)>3:
    quick=page.replace('/*FULL*/',"by('play').hidden=true;by('quick').querySelector('small').textContent='Instant · CPU or local two-player';by('status').hidden=true;")
    Path(sys.argv[3]).write_text(quick.replace('<!--LOADING_GUIDE-->',''),encoding='utf-8')
    if not (dst/'manifest.json').exists():sys.exit(0)
match=re.search(r'const config=(.*?);',(export/'index.html').read_text())
if not match: raise ValueError('Missing export configuration')
loader='const files='+ (dst/'manifest.json').read_text()+',config='+match[1]+';'+text('loading-guide.js')+'\n'+text('loader.js')
page=page.replace('<!--LOADING_GUIDE-->',text('loading-guide.html')).replace('</style>',text('loading-guide.css')+'</style>',1)
t=page.replace('<!--ENGINE-->','<script src="index.js"></script>').replace('/*FULL*/',loader)
(dst/'index.html').write_text(t,encoding='utf-8')
paths=sorted([p.name for p in dst.glob('index*') if p.suffix in ['.html','.png','.js']])
# Portraits are launcher UI, never game blocks. Only ship art, not Godot sidecars.
(dst/'kit').mkdir(exist_ok=True)
for asset in sorted((src/'kit').iterdir()):
    if asset.suffix not in ('.webp','.png'): continue
    rel='kit/'+asset.name
    shutil.copyfile(asset,dst/rel)
    paths.append(rel)
version=hashlib.sha256(b''.join((dst/p).read_bytes() for p in paths)).hexdigest()
(dst/'sw.js').write_text((src/'sw.js').read_text().replace('VERSION_KEY',version).replace('UI_PATHS',json.dumps(paths)))
