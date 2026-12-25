"""Where each recording sits inside Anomaly's db\\sounds\\sounds_voices.db0, so the check page can play it from the
player's own archive. The archive packs each file with LZO1X; a packed file ends with the bytes 11 00 00.

find(archive, wanted) -> {md5: [offset, packed length, unpacked length]}; packed length 0: stored as it is.
"""
import collections, hashlib, mmap, multiprocessing, os, re


def unpack(b, i):
    """LZO1X from b[i]; returns (data, end position)."""
    out = bytearray()
    t = b[i]
    state = 0
    if t > 17:
        i += 1
        t -= 17
        out += b[i:i + t]
        i += t
        state = t if t < 4 else 4
    while True:
        t = b[i]
        i += 1
        if t < 16:
            if state == 0:
                if t == 0:
                    while b[i] == 0:
                        t += 255
                        i += 1
                    t += 15 + b[i]
                    i += 1
                out += b[i:i + t + 3]
                i += t + 3
                state = 4
                continue
            dist = (t >> 2) + (b[i] << 2) + (1 if state < 4 else 2049)
            i += 1
            n, state = (2 if state < 4 else 3), t & 3
        elif t >= 64:
            dist = ((t >> 2) & 7) + (b[i] << 3) + 1
            i += 1
            n, state = (t >> 5) + 1, t & 3
        else:
            mask = 31 if t >= 32 else 7
            n = t & mask
            if n == 0:
                while b[i] == 0:
                    n += 255
                    i += 1
                n += mask + b[i]
                i += 1
            n += 2
            low = b[i] | b[i + 1] << 8
            i += 2
            dist, state = (low >> 2) + 1, low & 3
            if t < 32:
                dist += ((t & 8) << 11) + 16383
                if dist == 16384:  # end mark
                    return bytes(out), i
        p = len(out) - dist
        if p < 0:
            raise ValueError("bad distance")
        if dist >= n:
            out += out[p:p + n]
        else:
            out += (out[p:] * (n // dist + 1))[:n]
        if state:
            out += b[i:i + state]
            i += state


def _open(archive):
    global _map
    f = open(archive, "rb")
    _map = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)


def _one(o):
    """BOS page at o: packed from o-1 (one literal-run byte before it), or stored."""
    try:
        data, end = unpack(_map, o - 1)
        if data[:4] == b"OggS":
            return hashlib.md5(data).hexdigest(), o - 1, end - o + 1, len(data)
    except (ValueError, IndexError):
        pass


def find(archive, wanted):
    """wanted: {md5: path of the unpacked file}"""
    _open(archive)
    starts = [x.start() for x in re.finditer(rb"OggS\x00\x02", _map)]
    found = {}
    with multiprocessing.Pool(max(1, os.cpu_count() // 2), _open, (archive,)) as pool:
        for r in pool.imap_unordered(_one, starts, 32):
            if r and r[0] in wanted:
                found[r[0]] = list(r[1:])
    rest = collections.defaultdict(list)
    for h, path in wanted.items():
        if h not in found:
            data = open(path, "rb").read()
            rest[data[:58]].append((h, data))
    for o in starts:
        for h, data in rest.get(_map[o:o + 58], ()):
            if h not in found and _map[o:o + len(data)] == data:
                found[h] = [o, 0, len(data)]
    return found
