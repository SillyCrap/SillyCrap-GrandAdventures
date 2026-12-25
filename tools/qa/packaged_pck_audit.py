"""Audit unencrypted embedded Godot 4.8 PCK v4 archive; no data extraction."""
import struct, hashlib, json, pathlib, sys
p=pathlib.Path(sys.argv[1])
with p.open('rb') as f:
    f.seek(-12,2); n,magic=struct.unpack('<Q4s',f.read(12)); assert magic==b'GDPC'
    start=f.seek(-(n+12),2); h=f.read(104); mag,ver,major,minor,patch,flags,base,directory=struct.unpack_from('<4s5I2Q',h)
    assert mag==magic and ver==4 and flags==2
    f.seek(start+directory); count,=struct.unpack('<I',f.read(4)); entries={}
    for _ in range(count):
        length,=struct.unpack('<I',f.read(4)); path=f.read(length).rstrip(b'\x00').decode()
        offset,size,md5,fl=struct.unpack('<QQ16sI',f.read(36)); assert path not in entries
        assert start+base+offset+size<=start+directory
        entries[path]=(start+base+offset,size,md5,fl)
    def read(path):
        at,size,md5,fl=entries[path]; assert fl==0,(path,fl)
        f.seek(at); data=f.read(size); assert hashlib.md5(data).digest()==md5,path
        return data
    raw=read('assets/prebaked_cache/manifest.json'); manifest=json.loads(raw)
    failed=[]
    for collection,prefix in [('imports',''),('artifacts','assets/prebaked_cache/')]:
        for path,record in manifest[collection].items():
            rel=prefix+path.removeprefix('res://')
            if rel not in entries: failed.append((rel,'missing'));continue
            data=read(rel)
            if len(data)!=record['bytes'] or hashlib.sha256(data).hexdigest()!=record['sha256']: failed.append((rel,'identity mismatch'))
    forbidden=[path for path in entries if path.startswith(('user-data/','user-data-final/','final-release-data/','final-linux/','final-smoke-data/','tools/','tests/')) or 'combined_building_reference' in path]
    print('PACK_ENTRY_COUNT',count,'PCK_VERSION',ver,'ENGINE',major,minor,patch)
    print('PACK_MANIFEST_SHA',hashlib.sha256(raw).hexdigest(),'import_count',len(manifest['imports']),'artifact_count',len(manifest['artifacts']))
    print('PACK_IDENTITY_FAILURES',len(failed),failed[:12])
    print('PACK_FORBIDDEN_PATHS',len(forbidden),forbidden[:12])
    print('PACK_COMPILED_SIGNATURE','assets/prebaked_cache/signature.gdc' in entries,'PROJECT_BINARY','project.binary' in entries)
    assert not failed and not forbidden and 'assets/prebaked_cache/signature.gdc' in entries and 'project.binary' in entries
