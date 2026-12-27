"""Run on the Godot 4.7.2 Android export before final zipalign and signing."""
import sys
import zipfile
import copy

# Android 12+ windowSplashScreenBackground points at the adaptive launcher
# background. Replace just this reference with opaque ARGB black. Guard
# against template changes by matching the adjacent branding attribute.
old = bytes.fromhex('2c060101 08000001 01000a7f 2f060101 08000001 0f00067f')
new = bytes.fromhex('2c060101 0800001c 000000ff') + old[12:]
with zipfile.ZipFile(sys.argv[1]) as src:
    table = src.read('resources.arsc')
    if table.count(old) != 1:
        raise SystemExit('Unexpected Android splash theme. Inspect template before signing.')
    with zipfile.ZipFile(sys.argv[2], 'w') as out:
        for member in src.infolist():
            name = member.filename
            if name.startswith('META-INF/') and name.endswith(('.RSA','.SF','.DSA','.EC','MANIFEST.MF')):
                continue
            data = table.replace(old,new) if name == 'resources.arsc' else src.read(member)
            info = copy.copy(member)
            info.extra = b''
            out.writestr(info, data)
