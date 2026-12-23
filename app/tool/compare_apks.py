"""Compare two APKs entry by entry, leaving out the signature: what F-Droid checks when it
reproduces a build. Exit 0 when they hold the same files with the same bytes.

    python3 tool/compare_apks.py one.apk other.apk
"""
import re
import sys
import zipfile

# The v1 signature's files; the v2 and v3 signatures sit outside the entries altogether.
SIGNATURE = re.compile(r'^META-INF/([^/]+\.(SF|RSA|DSA|EC)|MANIFEST\.MF)$')


def entries(path):
    with zipfile.ZipFile(path) as z:
        return {i.filename: (i.CRC, i.file_size, i.compress_type)
                for i in z.infolist() if not SIGNATURE.match(i.filename)}


def main(a, b):
    ea, eb = entries(a), entries(b)
    differ = sorted(n for n in ea.keys() & eb.keys() if ea[n] != eb[n])
    only_a, only_b = sorted(ea.keys() - eb.keys()), sorted(eb.keys() - ea.keys())
    for n in differ:
        print('differs:', n)
    for n in only_a:
        print('only in the first:', n)
    for n in only_b:
        print('only in the second:', n)
    same = not (differ or only_a or only_b)
    print(f'{len(ea)} entries: ' + ('the same' if same else 'NOT the same'))
    return 0 if same else 1


if __name__ == '__main__':
    sys.exit(main(*sys.argv[1:3]))
