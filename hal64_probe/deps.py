import struct, sys, subprocess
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
    return r
avail = set(subprocess.run(['adb','shell','ls /vendor/lib64 /vendor/lib64/hw /apex/com.android.vndk.v30/lib64 /system/lib64 2>/dev/null'],capture_output=True,text=True).stdout.split())
for f in sys.argv[1:]:
    r = needed(f)
    print(f, 'NEEDED:', r)
    print('  MISSING on device:', [x for x in r if x not in avail])
