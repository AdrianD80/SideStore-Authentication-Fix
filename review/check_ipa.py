"""Fingerprint the original unsigned test build without installing or executing it."""
import hashlib,plistlib,re,sys,zipfile
from pathlib import Path
ipa=Path(sys.argv[1])
expected='365ad5ad81460d5e8e3c356edd894ca6bf8346df4443d9dcac230717a4ee05fb'
digest=hashlib.sha256(ipa.read_bytes()).hexdigest()
print('SHA-256',digest)
if digest!=expected: sys.exit('Different file. This check only accepts the original unsigned IPA.')
base='Payload/SideStore.app/'
with zipfile.ZipFile(ipa) as z:
    if z.testzip() is not None: sys.exit('Corrupt ZIP')
    p=plistlib.loads(z.read(base+'Info.plist'))
    print(p['CFBundleIdentifier'],p['CFBundleShortVersionString'],p['CFBundleVersion'],p['DTXcodeBuild'])
    if hashlib.sha256(z.read(base+'SideBackup.ipa')).hexdigest()!='6c3b8ad4a433bd3d3f479af15f6dff2f60c6c11359156b341364fd71bbe59379': sys.exit('SideBackup mismatch')
    code=z.read(base+'SideStore')
    markers=[b'[Anisette Identity Check] identifier=',b'SideStore.AnisetteIdentity',b'Stored Anisette identity or provisioning data is invalid.',b'[Anisette Identity Check] header-device-id=',b'v3/get_headers returned HTTP ',b'Using provisioned v3 headers (legacy fallback disabled)',b'remote-v3 serial=known-compatible, provisioning-headers=forced']
    for marker in markers:
        if marker not in code: sys.exit('Missing binary marker')
    print('Matched embedded backup and',len(markers),'markers. Source equivalence remains unproven.')
    for path in [base+'SideStore',base+'PlugIns/AltWidgetExtension.appex/AltWidgetExtension']:
        if b'/Users/' in z.read(path): print('Privacy warning: local paths in',path)
