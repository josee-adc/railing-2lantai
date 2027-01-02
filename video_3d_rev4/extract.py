#!/usr/bin/env python3
"""Extract the Rev.4 V6-Light 3D model piece-by-piece (same geometry as railing_3d_final_v6_rev4.dxf/.stl)
by re-running the project's own Builder3D with recording hooks. Outputs model.json for the Three.js renderer.
Repo files are NOT written (saveas / save_stl are patched to no-op)."""
import json, os, sys, functools
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, REPO)
import generate_cad_dxf_stl_rev4 as G

B = G.Builder3D
B._depth = 0
orig_init = B.__init__

def init(self):
    orig_init(self)
    self.pieces = []  # list of dict(layer, tris[])
    self._cur = None

B.__init__ = init

for name in ["box3d", "cyl3d", "sloped_bar_xz", "diag_web_xz", "diag_web_yz", "rod3d_tb"]:
    fn = getattr(B, name)
    def wrap(fn=fn):
        @functools.wraps(fn)
        def w(self, lay, *a, **k):
            top = B._depth == 0
            if top:
                self._cur = {"layer": lay, "tris": []}
            B._depth += 1
            try:
                fn(self, lay, *a, **k)
            finally:
                B._depth -= 1
            if top:
                if self._cur["tris"]:
                    self.pieces.append(self._cur)
                self._cur = None
        return w
    setattr(B, name, wrap())

oq, ot = B._add_quad, B._add_tri
def aq(self, lay, p0, p1, p2, p3):
    oq(self, lay, p0, p1, p2, p3)
    if self._cur is not None:
        self._cur["tris"] += [p0, p1, p2, p0, p2, p3]
def at(self, lay, p0, p1, p2):
    ot(self, lay, p0, p1, p2)
    if self._cur is not None:
        self._cur["tris"] += [p0, p1, p2]
B._add_quad, B._add_tri = aq, at
B.save_stl = lambda self, path: None

captured = {}
orig_new = G.ezdxf.new
def new(*a, **k):
    doc = orig_new(*a, **k)
    doc.saveas = lambda *a, **k: None
    return doc
G.ezdxf.new = new

orig_B_init = B.__init__
def init2(self):
    orig_B_init(self)
    captured["b"] = self
B.__init__ = init2

G.build_3d_v6_rev3()
b = captured["b"]
out = []
ntri = 0
for p in b.pieces:
    flat = [round(c, 1) for v in p["tris"] for c in v]
    ntri += len(p["tris"]) // 3
    out.append({"l": p["layer"], "v": flat})
dst = os.path.join(os.path.dirname(os.path.abspath(__file__)), "model.json")
with open(dst, "w") as f:
    json.dump(out, f, separators=(",", ":"))
from collections import Counter
c = Counter(p["layer"] for p in b.pieces)
print(f"pieces={len(out)} tris={ntri} (stl tris={len(b.tris)})")
for k, v in sorted(c.items()):
    print(f"  {k:18s} {v}")
