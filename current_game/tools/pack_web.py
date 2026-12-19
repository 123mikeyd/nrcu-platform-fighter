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
        if size>=BLOCK//2: items.append((base+offset,size,name.endswith(b'positions.bin')))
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
        if pose:
            a=np.frombuffer(raw,dtype='<f4');q=(a*1024).astype('<i2');q[(a==0)&np.signbit(a)]=-32768
            exact=q.astype('<f4')/1024;exact[q==-32768]=-0.0
            if exact.tobytes()==raw:
                data=q.view('u1').reshape(-1,2).T.tobytes();codec=1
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
