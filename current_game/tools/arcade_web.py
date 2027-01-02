"""Web-only staging. Requires numpy. Never changes source art."""
import argparse, shutil, re
from pathlib import Path
import numpy as np


SOURCE = Path(__file__).resolve().parents[1]

def stage(dest):
    if dest == SOURCE or SOURCE in dest.parents or dest.exists():
        raise ValueError('Pass a new staging directory outside the source tree')
    shutil.copytree(SOURCE, dest, ignore=shutil.ignore_patterns('.godot', 'builds', '.git', 'arcade.html', 'sunset.webp', 'title.woff2'))
    tune(dest)

def tune(dest):
    images = samples = 0
    worst = 0.0
    # Same Web-only limits for fighter textures outside assets/. Do not touch UI or source files.
    from itertools import chain
    for p in chain((dest/'assets').rglob('*.import'),
                   (dest/'newcomers').glob('*/*albedo*.jpg.import'),
                   (dest/'quark').glob('quark_texture*.png.import')):
        original = p.with_suffix('')
        if original.suffix.lower() not in ('.png','.jpg','.webp','.jpeg') or original.stat().st_size < 180000: continue
        text = p.read_text()
        if 'importer="texture"' not in text: continue
        # Do not recompress normal maps or data channels as color.
        if not re.search('normal|roughness|metallic|mask|_orm|height|displacement',p.name,re.I):
            text = re.sub(r'^compress/mode=\d+', 'compress/mode=1', text, flags=re.M)
            text = re.sub(r'^compress/lossy_quality=.*', 'compress/lossy_quality=0.82', text, flags=re.M)
            text = text.replace('detect_3d/compress_to=1','detect_3d/compress_to=0')
        # An atlas holds many pictures side by side; shrinking it to 1024 blurs every one of them.
        if 'atlas' not in p.name: text = text.replace('process/size_limit=0','process/size_limit=1024')
        p.write_text(text); images += 1
    # Keep float32 stride for CPU hit tests and GPU upload. Zero noisy mantissa bits
    # for HTTP compression, without a decoder or unpack pass on the game thread.
    for p in (dest/'assets').rglob('*positions.bin'):
        if p.parts[-2] == 'rko_active_branches' or {'rko_active_branches','don_corkscrew'} & set(p.parts) or 'contact_' in p.name: continue
        data = np.memmap(p,mode='r+',dtype='<f4')
        if not np.isfinite(data).all() or np.max(abs(data)) > 4: raise ValueError(p)
        rounded = np.rint(data * 1024) / 1024
        worst = max(worst,float(np.max(abs(rounded-data))))
        data[:] = rounded; data.flush(); samples += data.size
    print(dict(textures=images,coordinates=samples,max_position_error=worst))

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('directory',type=Path)
    stage(parser.parse_args().directory.resolve())
