"""Pack the staged Godot 4.7 export as reusable, independently verified gzip blocks."""
import concurrent.futures, gzip, hashlib, json, shutil, struct, sys
from pathlib import Path
import numpy as np

BLOCK=4*1024*1024

def ranges(f):
    if f.read(8)!=b'GDPC\x04\0\0\0': raise ValueError('Need PCK v4')
    f.seek(24);base,idx=struct.unpack('<QQ',f.read(16));f.seek(idx)
    def uint(): return struct.unpack('<I',f.read(4))[0]
    items=[]
    for _ in range(uint()):
        name=f.read(uint()).rstrip(b'\0'); offset,size=struct.unpack('<QQ',f.read(16));f.read(20)
        if size>=BLOCK//2: items.append((base+offset,size,1 if name.endswith(b'positions.bin') else (2 if name.endswith(b'normals.bin') else 0)))
    cursor=0
    for start,size,pose in sorted(items):
        if start<cursor: continue
        if start>cursor: yield cursor,start-cursor,False
        yield start,size,pose
        cursor=start+size
    yield cursor,f.seek(0,2)-cursor,False

def build(src,dst):
    dst.mkdir(parents=True,exist_ok=True); blocks=dst/'blocks';blocks.mkdir(exist_ok=True)
    def encode(task):
        p,start,n,pose=task
        with p.open('rb') as f: f.seek(start);raw=f.read(n)
        data=raw; codec=0
        if pose == 1:
            a=np.frombuffer(raw,dtype='<f4');q=(a*1024).astype('<i2');q[(a==0)&np.signbit(a)]=-32768
            exact=q.astype('<f4')/1024;exact[q==-32768]=-0.0
            if exact.tobytes()==raw:
                data=q.view('u1').reshape(-1,2).T.tobytes();codec=1
        # Animation atlases store 8192 or 16384 XYZ samples per frame. Predict each
        # 16-bit word from the preceding frame within this block; no dependency on
        # earlier downloads. Preserve the exact bit patterns, including negative zero.
        if (codec == 1 or pose == 2) and n >= 196608:
            words = q.view('<u2') if codec else np.frombuffer(raw,dtype='<u2')
            # Pick the better temporal predictor on a small sample, then check the
            # actual compressed size against the original fallback representation.
            def predict(a, stride):
                delta=a.copy()
                delta[stride:] -= a[:-stride]
                zig=(delta << 1) ^ (0-(delta >> 15))
                return zig.view('u1').reshape(-1,2).T.tobytes()
            stride=min((24576,49152),key=lambda k: len(gzip.compress(predict(words[:147456],k),1,mtime=0)))
            candidate=gzip.compress(predict(words,stride),compresslevel=4,mtime=0)
            blob=gzip.compress(data,compresslevel=4,mtime=0)
            if len(candidate)<len(blob):
                # 2/3: positions; 4/5: normal words. Odd variants use the longer stride.
                codec=(2 if codec else 4)+int(stride==49152)
                blob=candidate
        else:
            blob=gzip.compress(data,compresslevel=4,mtime=0)
        key=hashlib.sha256(blob).hexdigest();(blocks/key).write_bytes(blob)
        return [key,len(blob),n,codec]
    manifest={}
    for name in ['index.pck','index.wasm']:
        p=src/name
        with p.open('rb') as f: spans=list(ranges(f)) if name.endswith('pck') else [(0,p.stat().st_size,False)]
        tasks=[(p,start+i,min(BLOCK,n-i),pose) for start,n,pose in spans for i in range(0,n,BLOCK)]
        with concurrent.futures.ThreadPoolExecutor(6) as pool: manifest[name]=list(pool.map(encode,tasks))
        assert sum(x[2] for x in manifest[name])==p.stat().st_size
        print(name,p.stat().st_size,sum(x[1] for x in manifest[name]),len(tasks),flush=True)
    (dst/'manifest.json').write_text(json.dumps(manifest,separators=(',',':')))
    for p in src.glob('index*'):
        if p.suffix in ['.png','.js','.html']: shutil.copy2(p,dst/p.name)

if __name__=='__main__':build(Path(sys.argv[1]),Path(sys.argv[2]))
