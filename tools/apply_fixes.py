"""Put corrections from the check page (npcsub_fixes_*.json) into lines/*.txt.

Usage: python apply_fixes.py <fixes.json> [...]            shows what would change, writes nothing
       python apply_fixes.py --apply <fixes.json> [...]    writes the texts; then run build_lines.py
       python apply_fixes.py --skip 3,8 --apply <file>     without the entries with these numbers
A file comes from a player, so everything in it is checked and nothing in it is trusted. An entry is left out when the text
has changed since the page was made. When two files correct the same line differently, neither is applied. Entries marked
correct go to checked.json (id -> texts), so the next page no longer calls them unsure.
"""
import argparse, glob, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
LINES, CHECKED = os.path.join(HERE, "lines"), os.path.join(HERE, "checked.json")


def pairs(x):
    return isinstance(x, list) and all(isinstance(r, list) and len(r) == 2 and all(isinstance(s, str) for s in r) for r in x)


def problem(rows):
    for ru, en in rows:
        for s in (ru, en):
            if not s.strip() or s != " ".join(s.split()) or "|" in s or len(s) > 1000:
                return "empty, too long, or with | or odd spaces"
            if s.startswith(("#", "==")):
                return "starts with # or =="
        if not en.isascii() or not en.isprintable():
            return "English has letters the game cannot show"
        try:
            ru.encode("cp1251")
        except UnicodeEncodeError:
            return "Russian has letters the game cannot show"


def load():
    """{file: raw rows}, {id: [file, index of the header row, index of each text row]}"""
    files, where = {}, {}
    for path in sorted(glob.glob(os.path.join(LINES, "*.txt"))):
        voice, rows, cur = os.path.basename(path)[:-4], open(path, encoding="utf-8", newline="").read().split("\n"), None
        files[path] = rows
        for i, raw in enumerate(rows):
            line = raw.strip()
            if line.startswith("=="):
                cur = where[voice + "_" + line[2:].split("|")[0].strip()] = [path, i, []]
            elif line and not line.startswith("#"):
                cur[2].append(i)
    return files, where


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--skip", default="")
    ap.add_argument("fixes", nargs="+")
    args = ap.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    skip = {int(x) for x in args.skip.split(",") if x}
    files, where = load()

    def current(rid):
        path, _, idx = where[rid]
        return [[x.strip() for x in files[path][i].split(" | ")][1:] for i in idx]

    wanted, good, num, left = {}, set(), 0, 0  # wanted: {id: {json of the new rows: names}}
    for path in args.fixes:
        data = json.load(open(path, encoding="utf-8"))
        if not isinstance(data, dict) or data.get("format") != "npcsub-fixes" or not isinstance(data.get("items"), list):
            sys.exit("%s: not a fixes file" % path)
        who = str(data.get("by") or "no name")[:60]
        print("== %s: %s, %d entries" % (os.path.basename(path), who, len(data["items"])))
        for e in data["items"]:
            num += 1
            ids = e.get("ids") if isinstance(e, dict) else None
            if not isinstance(ids, list) or not ids or not all(isinstance(i, str) for i in ids) or not pairs(e.get("was")):
                print("#%d LEFT OUT: damaged entry" % num)
                left += 1
                continue
            now, note = e.get("now"), str(e.get("note") or "")[:500]
            use = [i for i in ids if i in where and current(i) == e["was"]]
            why = (None if use else "the text has changed since, or is gone")
            if now is not None and not why:
                why = "damaged entry" if not pairs(now) or (now and len(now) != len(e["was"])) else problem(now)
            if why or num in skip:
                print("#%d LEFT OUT (%s): %s" % (num, why or "--skip", ids[0]))
                left += 1
                continue
            if now is None and not note:
                good.update(use if e.get("ok") is True else [])
                continue
            print("#%d %s%s" % (num, ids[0], " and %d more" % (len(use) - 1) if len(use) > 1 else ""))
            if now == []:
                print("   REMOVE: " + " / ".join(r[0] for r in e["was"]))
            for a, b in zip(e["was"], now or []):
                for x, y in zip(a, b):
                    if x != y:
                        print("   - %s\n   + %s" % (x, y))
            if note:
                print("   comment: " + " ".join(note.split()))
            if now is not None:
                for i in use:
                    wanted.setdefault(i, {}).setdefault(json.dumps(now), []).append(who)
            elif e.get("ok") is True:
                good.update(use)
    clash = {i for i, v in wanted.items() if len(v) > 1}
    for i in sorted(clash):
        print("CONFLICT, not applied: %s" % i)
        for rows, who in wanted[i].items():
            print("   %s: %s" % (", ".join(who), " / ".join(" = ".join(r) for r in json.loads(rows)) or "(remove)"))
    for i in sorted(good & set(wanted)):
        print("NOTE: somebody marked the old text of %s as correct" % i)
    todo = {i: json.loads(next(iter(v))) for i, v in wanted.items() if i not in clash}
    print("%d texts to change, %d confirmed, %d left out, %d conflicts" % (len(todo), len(good - set(wanted)), left, len(clash)))
    if not args.apply:
        return print("Nothing written (add --apply).")
    checked = json.load(open(CHECKED, encoding="utf-8")) if os.path.exists(CHECKED) else {}
    for i in good - set(wanted):
        checked[i] = current(i)
    touched = set()
    for i, rows in todo.items():
        path, head, idx = where[i]
        touched.add(path)
        for k, r in zip(idx, rows):
            end = "\r" if files[path][k].endswith("\r") else ""
            files[path][k] = " | ".join([files[path][k].split(" | ")[0].strip()] + r) + end
        if rows:
            checked[i] = rows
        else:
            for k in [head] + idx:
                files[path][k] = None
            checked.pop(i, None)
    for path in touched:
        with open(path, "w", encoding="utf-8", newline="") as f:
            f.write("\n".join(x for x in files[path] if x is not None))
    with open(CHECKED, "w", encoding="utf-8", newline="\n") as f:
        json.dump(checked, f, ensure_ascii=False, indent=0, sort_keys=True)
        f.write("\n")
    print("Written. Now run build_lines.py.")


if __name__ == "__main__":
    main()
