"""Compare file contents, executable bits and symlink targets without following links."""
from pathlib import Path
import hashlib,sys,os
def tree(root):
    files={}
    for p in Path(root).rglob('*'):
        key=str(p.relative_to(root))
        if p.is_symlink(): files[key]=('link',os.readlink(p))
        elif p.is_file(): files[key]=(bool(p.stat().st_mode & 0o111),hashlib.sha256(p.read_bytes()).hexdigest())
    return files
a,b=map(tree,sys.argv[1:])
for path in sorted(a.keys()|b.keys()):
    if a.get(path)!=b.get(path): print('Difference:',path)
if a!=b or not a: sys.exit(1)
print('Identical entries:',len(a))
