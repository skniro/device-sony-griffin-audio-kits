import struct, subprocess, os, re, sys
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pull64')
os.makedirs(OUT, exist_ok=True)

def needed(p):
    d = open(p, 'rb').read(); c = d[4]; le = '<'
    if c == 1:
        sh = struct.unpack_from(le+'I', d, 0x20)[0]; es, n, si = struct.unpack_from(le+'HHH', d, 0x2e)
        S = [struct.unpack_from(le+'IIIIIIIIII', d, sh+i*es) for i in range(n)]; fmt = le+'ii'
    else:
        sh = struct.unpack_from(le+'Q', d, 0x28)[0]; es, n, si = struct.unpack_from(le+'HHH', d, 0x3a)
        S = [struct.unpack_from(le+'IIQQQQIIQQ', d, sh+i*es) for i in range(n)]; fmt = le+'qq'
    dyn = [s for s in S if s[1] == 6][0]; ds = S[dyn[6]]; w = struct.calcsize(fmt); r = []
    for i in range(0, dyn[5], w):
        t, v = struct.unpack_from(fmt, d, dyn[4]+i)
        if t == 1: r.append(d[ds[4]+v:d.index(b'\0', ds[4]+v)].decode())
    return c, r

def sh(cmd):
    return subprocess.run(['adb', 'shell', cmd], capture_output=True, text=True).stdout

SEARCH = ['/vendor/lib64', '/vendor/lib64/hw', '/vendor/lib64/soundfx', '/apex/com.android.vndk.v30/lib64']
SYS_LLNDK = set('libc.so libm.so libdl.so liblog.so libandroid_net.so libnativewindow.so libvndksupport.so libsync.so libmediandk.so libbinder_ndk.so libEGL.so libGLESv1_CM.so libGLESv2.so libGLESv3.so libneuralnetworks.so libselinux.so libft2.so libvulkan.so libz.so libRS.so libcgrouprc.so libclang_rt.asan-aarch64-android.so libdl_android.so'.split())
where = {}
for d in SEARCH:
    for f in sh(f'ls {d} 2>/dev/null').split():
        where.setdefault(f, f'{d}/{f}')

roots = sys.argv[1:]
todo = list(roots); seen = set(); missing = {}
while todo:
    name = todo.pop()
    if name in seen: continue
    seen.add(name)
    if name in SYS_LLNDK: continue
    if name.startswith('/'):
        path = name
    elif name in where:
        path = where[name]
    else:
        missing.setdefault(name, []).append('?'); continue
    if path.startswith('/apex/'):
        continue  # VNDK-core 64-bit present; trust it
    local = os.path.join(OUT, path.strip('/').replace('/', '__'))
    if not os.path.exists(local):
        subprocess.run(['adb', 'pull', path, local], capture_output=True)
    if not os.path.exists(local):
        missing.setdefault(name, []).append('pullfail'); continue
    c, r = needed(local)
    if c != 2: print('NOT 64-bit:', path)
    for x in r:
        if x not in where and x not in SYS_LLNDK:
            missing.setdefault(x, []).append(os.path.basename(path))
        todo.append(x)
print('checked', len(seen))
print('MISSING:', missing if missing else 'none')
