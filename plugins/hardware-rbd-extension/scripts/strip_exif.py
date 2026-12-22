"""Strip EXIF / GPS / text metadata from JPEG and PNG files, in place (standard library only).
usage: python3 -I strip_exif.py [--check] [paths...]        python3 -I strip_exif.py --self-test
Directories are walked recursively (.git skipped); no path means the current directory.
--check: write nothing, list the files that still carry metadata (METADATA <path>), exit 1 if any.
Lossless: the image data is copied byte for byte, never re-encoded.
JPEG: drops the APP1..APP15 and COM segments (EXIF, XMP, IPTC, comments), keeps APP0 (JFIF) and the image data.
PNG: drops the eXIf, tEXt, zTXt, iTXt and tIME chunks.
Given files with another extension are skipped with a note. A file that does not parse is left untouched and reported (exit 1).
"""
import os
import struct
import sys
import zlib

PNG_SIG = b'\x89PNG\r\n\x1a\n'
EXTS = ('.jpg', '.jpeg', '.png')
PNG_DROP = {b'eXIf', b'tEXt', b'zTXt', b'iTXt', b'tIME'}


def strip_jpeg(d):
    if d[:2] != b'\xff\xd8':
        raise ValueError('not a JPEG')
    out, i = [d[:2]], 2
    while i < len(d):
        if d[i] != 0xFF:
            raise ValueError(f'bad marker at {i}')
        while d[i + 1] == 0xFF:  # fill bytes allowed before a marker
            i += 1
        m = d[i + 1]
        if m == 0xDA:  # start of scan: the rest is image data
            out.append(d[i:])
            break
        if 0xD0 <= m <= 0xD9 or m == 0x01:  # markers without a length
            out.append(d[i:i + 2])
            i += 2
            continue
        n = struct.unpack('>H', d[i + 2:i + 4])[0]
        if not (0xE1 <= m <= 0xEF or m == 0xFE):
            out.append(d[i:i + 2 + n])
        i += 2 + n
    return b''.join(out)


def strip_png(d):
    if d[:8] != PNG_SIG:
        raise ValueError('not a PNG')
    out, i = [PNG_SIG], 8
    while i < len(d):
        n, kind = struct.unpack('>I4s', d[i:i + 8])
        if kind not in PNG_DROP:
            out.append(d[i:i + 12 + n])
        i += 12 + n
        if kind == b'IEND':
            break
    return b''.join(out)


def strip(path, check=False):
    d = open(path, 'rb').read()
    low = path.lower()
    if low.endswith(('.jpg', '.jpeg')):
        s = strip_jpeg(d)
    elif low.endswith('.png'):
        s = strip_png(d)
    else:
        print(f'skip {path}: not a JPEG / PNG')
        return False
    if check:
        if s != d:
            print(f'METADATA {path}')
        return s != d
    if s != d:
        with open(path + '.tmp', 'wb') as f:  # a failed write must not cut the original
            f.write(s)
        os.replace(path + '.tmp', path)
        print(f'stripped {path} ({len(d) - len(s)} bytes)')
    return False


def images(paths):
    for p in paths:
        if os.path.isdir(p):
            for root, dirs, files in os.walk(p):
                dirs[:] = [x for x in dirs if x != '.git']
                yield from (os.path.join(root, f) for f in sorted(files) if f.lower().endswith(EXTS))
        else:
            yield p


def self_test():
    jpg = (b'\xff\xd8' + b'\xff\xe0\x00\x04JF' + b'\xff\xe1\x00\x06Exif' + b'\xff\xfe\x00\x04hi'
           + b'\xff\xda\x00\x02' + b'\x12\x34\xff\xd9')
    assert strip_jpeg(jpg) == b'\xff\xd8\xff\xe0\x00\x04JF\xff\xda\x00\x02\x12\x34\xff\xd9'
    assert strip_jpeg(jpg.replace(b'\xff\xe1', b'\xff\xff\xe1')) == strip_jpeg(jpg)

    def chunk(k, body):
        return struct.pack('>I', len(body)) + k + body + struct.pack('>I', zlib.crc32(k + body))
    ihdr, idat, iend = chunk(b'IHDR', b'\0' * 13), chunk(b'IDAT', b'x'), chunk(b'IEND', b'')
    png = PNG_SIG + ihdr + chunk(b'eXIf', b'GPS') + chunk(b'tEXt', b'a\0b') + idat + iend
    assert strip_png(png) == PNG_SIG + ihdr + idat + iend
    print('self-test OK')


if __name__ == '__main__':
    if sys.argv[1:] == ['--self-test']:
        self_test()
        sys.exit(0)
    check = '--check' in sys.argv[1:]
    bad = 0
    for p in images([a for a in sys.argv[1:] if a != '--check'] or ['.']):
        try:
            if strip(p, check):
                bad = 1
        except (ValueError, IndexError, struct.error) as e:
            print(f'ERROR {p}: {e}, left untouched')
            bad = 1
    sys.exit(bad)
