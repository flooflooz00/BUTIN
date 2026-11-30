# Usage : python tools/glb_unlit_fix.py assets/kenney_characters/*.glb
# À relancer si on retélécharge les personnages Kenney (pour que les personnages soient éclairés comme le décor).
# Retire l'extension KHR_materials_unlit des fichiers GLB (non gérée par Godot 4.0).
import json, struct, sys
for p in sys.argv[1:]:
    data = open(p, 'rb').read()
    jlen = struct.unpack_from('<I', data, 12)[0]
    j = json.loads(data[20:20 + jlen])
    for key in ('extensionsRequired', 'extensionsUsed'):
        if key in j:
            j[key] = [e for e in j[key] if e != 'KHR_materials_unlit']
            if not j[key]:
                del j[key]
    for m in j.get('materials', []):
        ext = m.get('extensions', {})
        ext.pop('KHR_materials_unlit', None)
        if not ext and 'extensions' in m:
            del m['extensions']
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * ((4 - len(js) % 4) % 4)
    rest = data[20 + jlen:]
    out = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + len(rest)) + struct.pack('<II', len(js), 0x4E4F534A) + js + rest
    open(p, 'wb').write(out)
    print('ok', p.split('/')[-1])
