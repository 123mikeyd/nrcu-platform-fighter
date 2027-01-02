"""Make the bone order of a re-exported GLB identical to a reference GLB.

python3 glb_order.py <reference.glb> <target.glb>

Godot numbers bones in glTF node order, and Blender's exporter writes bones alphabetically. This renumbers
the nodes in the JSON chunk (node list, children, scene roots, skin joint references; no geometry or skin
data changes) so the target's bones come out in the reference's order.
"""
import json, struct, sys


def read(path):
    b = open(path, "rb").read()
    _, _, length = struct.unpack_from("<III", b, 0)
    off = 12; chunks = []
    while off < length:
        clen, ctype = struct.unpack_from("<II", b, off)
        chunks.append([ctype, b[off + 8: off + 8 + clen]]); off += 8 + clen
    return json.loads(chunks[0][1].decode("utf-8")), chunks


def write(path, js, chunks):
    raw = json.dumps(js, separators=(",", ":")).encode("utf-8")
    raw += b" " * ((4 - len(raw) % 4) % 4)
    chunks[0][1] = raw
    body = b"".join(struct.pack("<II", len(c[1]), c[0]) + c[1] for c in chunks)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 12 + len(body)) + body)


def main(ref_path, tgt_path):
    ref, _ = read(ref_path); tgt, chunks = read(tgt_path)
    tnames = [n.get("name") for n in tgt["nodes"]]
    joints = set(tgt["skins"][0]["joints"])
    # new node order: the reference's node order for every bone, everything else after, unchanged
    order = [tnames.index(n.get("name")) for n in ref["nodes"] if n.get("name") in tnames and tnames.index(n.get("name")) in joints]
    order += [i for i in range(len(tnames)) if i not in order]
    assert sorted(order) == list(range(len(tnames)))
    remap = {old: new for new, old in enumerate(order)}
    tgt["nodes"] = [tgt["nodes"][old] for old in order]
    ref_kids = {n.get("name"): [ref["nodes"][c].get("name") for c in n.get("children", [])] for n in ref["nodes"]}
    for n in tgt["nodes"]:
        if "children" in n:
            kids = [remap[c] for c in n["children"]]
            want = ref_kids.get(n.get("name"), [])
            rank = {name: k for k, name in enumerate(want)}
            kids.sort(key=lambda c: (rank.get(tgt["nodes"][c].get("name"), 10 ** 6), c))
            n["children"] = kids
    for sc in tgt.get("scenes", []): sc["nodes"] = [remap[c] for c in sc["nodes"]]
    for sk in tgt.get("skins", []):
        sk["joints"] = [remap[c] for c in sk["joints"]]
        if "skeleton" in sk: sk["skeleton"] = remap[sk["skeleton"]]
    for an in tgt.get("animations", []):
        for ch in an.get("channels", []):
            if "node" in ch.get("target", {}): ch["target"]["node"] = remap[ch["target"]["node"]]
    write(tgt_path, tgt, chunks)
    print("glb_order: node order now follows", ref_path.split("/")[-1])


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
