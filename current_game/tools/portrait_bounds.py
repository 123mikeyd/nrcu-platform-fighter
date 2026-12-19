from pathlib import Path
from PIL import Image
import sys
base = Path(sys.argv[1])
bounds=[]
for p in sorted([*(base/'assets/costume_previews').glob('*.png'), *(base/'assets/character_select').glob('*full.png')]):
    with Image.open(p) as im:
        rect=im.convert('RGBA').getchannel('A').getbbox()
        if rect is None: continue
        x,y,r,b=rect
        w,h=im.size
        bounds.append(f'\t"res://{p.relative_to(base).as_posix()}":Rect2({x/w:.8f},{y/h:.8f},{(r-x)/w:.8f},{(b-y)/h:.8f}),')
f=base/'scripts/temple_match_setup.gd'
f.write_text(f.read_text().split('\nconst PORTRAIT_BOUNDS :=')[0].rstrip()+'\n\nconst PORTRAIT_BOUNDS := {\n'+'\n'.join(bounds)+'\n}\n')
print(len(bounds))
