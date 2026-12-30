"""소개 페이지에 쓰는 글자만 남긴 가벼운 글꼴을 만든다. 추가 도구 없이 파이썬만으로 돈다.
실행: python studio/tools/site/fonts.py   (저장소의 맨 위에서)
OFL의 조건대로 줄인 글꼴에는 다른 이름(Akasha Serif, Akasha Sans)을 붙이고 사용권 글을 함께 둔다."""
import struct, zlib, pathlib, shutil

SITE = pathlib.Path('studio/site'); FONTS = pathlib.Path('game/assets/fonts')
KEEP = {b'head', b'hhea', b'maxp', b'OS/2', b'hmtx', b'cvt ', b'fpgm', b'prep', b'gasp', b'fvar', b'avar', b'HVAR', b'MVAR', b'STAT', b'name'}


def tables(raw):
    n = struct.unpack('>H', raw[4:6])[0]; out = {}
    for i in range(n):
        tag, _, off, size = struct.unpack('>4sIII', raw[12 + i * 16:28 + i * 16]); out[tag] = raw[off:off + size]
    return out


def chars(cmap):
    n = struct.unpack('>H', cmap[2:4])[0]; best = {}
    for i in range(n):
        off = struct.unpack('>HHI', cmap[4 + i * 8:12 + i * 8])[2]; kind = struct.unpack('>H', cmap[off:off + 2])[0]; found = {}
        if kind == 12:
            for g in range(struct.unpack('>I', cmap[off + 12:off + 16])[0]):
                a, b, c = struct.unpack('>III', cmap[off + 16 + g * 12:off + 28 + g * 12])
                for x in range(a, b + 1): found[x] = c + x - a
        elif kind == 4:
            seg = struct.unpack('>H', cmap[off + 6:off + 8])[0] // 2; p = off + 14
            ends = struct.unpack('>%dH' % seg, cmap[p:p + seg * 2]); p += seg * 2 + 2
            starts = struct.unpack('>%dH' % seg, cmap[p:p + seg * 2]); p += seg * 2
            deltas = struct.unpack('>%dH' % seg, cmap[p:p + seg * 2]); p += seg * 2
            for k in range(seg):
                ro = struct.unpack('>H', cmap[p + k * 2:p + k * 2 + 2])[0]
                for x in range(starts[k], min(ends[k], 0xFFFE) + 1):
                    g = x if ro == 0 else struct.unpack('>H', cmap[p + k * 2 + ro + (x - starts[k]) * 2:][:2])[0]
                    if ro == 0 or g: found[x] = (g + deltas[k]) & 0xFFFF
        if len(found) > len(best): best = found
    return best


def parts(data):
    """합쳐 만든 글자가 가리키는 다른 글자들"""
    if len(data) < 10 or struct.unpack('>h', data[:2])[0] >= 0: return []
    p, out = 10, []
    while True:
        flags, gid = struct.unpack('>HH', data[p:p + 4]); out.append(gid)
        p += 4 + (4 if flags & 1 else 2) + (2 if flags & 8 else 4 if flags & 64 else 8 if flags & 128 else 0)
        if not flags & 32: return out


def names(title):
    rows = [(1, title), (2, 'Regular'), (4, title), (6, title.replace(' ', '')), (13, 'SIL Open Font License 1.1')]
    head, body = b'', b''
    for nid, text in rows:
        enc = text.encode('utf-16-be'); head += struct.pack('>HHHHHH', 3, 1, 0x409, nid, len(enc), len(body)); body += enc
    return struct.pack('>HHH', 0, len(rows), 6 + len(rows) * 12) + head + body


def subset(src, dst, title, text):
    raw = tables(src.read_bytes()); cmap = chars(raw[b'cmap'])
    count = struct.unpack('>H', raw[b'maxp'][4:6])[0]; long = struct.unpack('>h', raw[b'head'][50:52])[0]
    loca = struct.unpack('>%dI' % (count + 1), raw[b'loca']) if long else [x * 2 for x in struct.unpack('>%dH' % (count + 1), raw[b'loca'])]
    glyf = raw[b'glyf']; use = {ord(c): cmap[ord(c)] for c in text if ord(c) in cmap}
    want, todo = {0}, list(use.values())
    while todo:
        g = todo.pop()
        if g not in want: want.add(g); todo += parts(glyf[loca[g]:loca[g + 1]])
    out = {t: d for t, d in raw.items() if t in KEEP}
    body, places = b'', []
    for g in range(count):
        places.append(len(body))
        if g in want: d = glyf[loca[g]:loca[g + 1]]; body += d + b'\0' * (-len(d) % 4)
    out[b'glyf'] = body; out[b'loca'] = struct.pack('>%dI' % (count + 1), *places, len(body))
    head = bytearray(raw[b'head']); head[50:52] = struct.pack('>h', 1); out[b'head'] = bytes(head)
    hm = bytearray(raw[b'hmtx']); many = struct.unpack('>H', raw[b'hhea'][34:36])[0]
    for g in range(min(many, count)):
        if g not in want: hm[g * 4:g * 4 + 4] = b'\0' * 4
    out[b'hmtx'] = bytes(hm)
    if b'gvar' in raw:  # 굵기를 바꾸는 자료도 쓰는 글자만
        v = raw[b'gvar']; axes, shared, so, gc, fl, base = struct.unpack('>HHIHHI', v[4:20])
        offs = struct.unpack('>%dI' % (gc + 1), v[20:24 + gc * 4]) if fl & 1 else [x * 2 for x in struct.unpack('>%dH' % (gc + 1), v[20:22 + gc * 2])]
        data, at = b'', []
        for g in range(gc):
            at.append(len(data))
            if g in want: d = v[base + offs[g]:base + offs[g + 1]]; data += d + b'\0' * (-len(d) % 4)
        tup = v[so:so + shared * axes * 2]; first = 20 + (gc + 1) * 4
        out[b'gvar'] = v[:4] + struct.pack('>HHIHHI', axes, shared, first, gc, 1, first + len(tup)) + struct.pack('>%dI' % (gc + 1), *at, len(data)) + tup + data
    groups = []
    for c, g in sorted(use.items()):
        if groups and groups[-1][1] == c - 1 and groups[-1][2] + c - groups[-1][0] == g: groups[-1][1] = c
        else: groups.append([c, c, g])
    out[b'cmap'] = struct.pack('>HHHHI', 0, 1, 3, 10, 12) + struct.pack('>HHIII', 12, 0, 16 + len(groups) * 12, 0, len(groups)) + b''.join(struct.pack('>III', *g) for g in groups)
    out[b'name'] = names(title); out[b'post'] = struct.pack('>IIhhIIIII', 0x30000, 0, struct.unpack('>h', raw[b'post'][8:10])[0], struct.unpack('>h', raw[b'post'][10:12])[0], 0, 0, 0, 0, 0)
    write(out, dst); print(dst.name, len(use), '자', dst.stat().st_size // 1024, 'KB')


def total(d):
    d += b'\0' * (-len(d) % 4); return sum(struct.unpack('>%dI' % (len(d) // 4), d)) & 0xFFFFFFFF


def write(out, dst):
    head = bytearray(out[b'head']); head[8:12] = b'\0' * 4; out[b'head'] = bytes(head)
    tags = sorted(out); n = len(tags); k = 1
    while k * 2 <= n: k *= 2
    sfnt = struct.pack('>IHHHH', 0x10000, n, k * 16, k.bit_length() - 1, n * 16 - k * 16); off = 12 + n * 16; whole = b''
    for t in tags:
        sfnt += struct.pack('>4sIII', t, total(out[t]), off, len(out[t])); whole += out[t] + b'\0' * (-len(out[t]) % 4); off += len(out[t]) + -len(out[t]) % 4
    head[8:12] = struct.pack('>I', (0xB1B0AFBA - total(sfnt + whole)) & 0xFFFFFFFF)
    sums = {t: total(out[t]) for t in tags}; out[b'head'] = bytes(head)
    rows, body, at = b'', b'', 44 + n * 20
    for t in tags:
        packed = zlib.compress(out[t], 9); packed = packed if len(packed) < len(out[t]) else out[t]
        rows += struct.pack('>4sIIII', t, at + len(body), len(packed), len(out[t]), sums[t]); body += packed + b'\0' * (-len(packed) % 4)
    dst.write_bytes(struct.pack('>4sIIHHIHHIIIII', b'wOFF', 0x10000, at + len(body), n, 0, off, 1, 0, 0, 0, 0, 0, 0) + rows + body)


if __name__ == '__main__':
    out = SITE / 'fonts'; out.mkdir(exist_ok=True)
    page = ''.join((SITE / f).read_text(encoding='utf-8') for f in ('index.html', 'heroes.js', 'page.js', 'style.css'))
    basic = ''.join(map(chr, range(32, 127))) + '·…—–‘’“”♡×→←↓▶ '
    # 바뀐 점은 GitHub에서 읽어 오므로 본문 글꼴에는 자주 쓰는 한글 2,350자를 모두 넣는다
    common = ''.join(bytes([a, b]).decode('euc-kr') for a in range(0xB0, 0xC9) for b in range(0xA1, 0xFF))
    subset(FONTS / 'Hahmlet.ttf', out / 'serif.woff', 'Akasha Serif', set(page + basic))
    subset(FONTS / 'Pretendard-Medium.ttf', out / 'sans.woff', 'Akasha Sans', set(page + basic + common))
    subset(FONTS / 'Pretendard-Bold.ttf', out / 'sans-bold.woff', 'Akasha Sans Bold', set(page + basic))
    for name in ('Hahmlet-OFL.txt', 'Pretendard-LICENSE.txt'): shutil.copy(FONTS / name, out / name)
