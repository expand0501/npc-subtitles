"""Edit one voice set's texts in the browser. Save writes tools/lines/<voice set>.txt and rebuilds the game files.

Usage: python edit_lines.py <voice set>     (from any folder; Ctrl+C stops it)
Serves only this PC (127.0.0.1) and opens the page in the default browser.
"""
import html, http.server, json, pathlib, subprocess, sys, webbrowser

TOOLS = pathlib.Path(__file__).resolve().parent
WS = TOOLS.parents[2]
ORIGINS = {"ce": WS / "mods/campfire-expanded/src/gamedata/sounds", "vanilla": WS / "external/unpacked/sounds_voices/sounds"}


def sounds(origin):
    """The sounds folder of a header origin: ce, vanilla or a voice mod's name, maybe followed by @<ms>."""
    mod = origin.rsplit("@", 1)[0]
    if mod in ORIGINS:
        return ORIGINS[mod]
    mo2 = json.loads((WS / "workspace.paths.json").read_text(encoding="utf-8-sig"))["mo2"]
    return pathlib.Path(mo2) / "mods" / mod / "gamedata" / "sounds"
PORT = 8765


def read_blocks(txt):
    """(comment lines at the top, [[header line, [[start, ru, en], ...]], ...])"""
    head, blocks = [], []
    for raw in txt.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if line.startswith("=="):
            blocks.append([line, []])
        elif line and not line.startswith("#"):
            blocks[-1][1].append([x.strip() for x in line.split(" | ")])
        elif not blocks:
            head.append(line)
    return head, blocks


def parts(header):
    rid, path, origin = [x.strip() for x in header[2:].split("|")]
    return rid, path, origin


def save(txt, changes):
    """changes: {id: [[start, ru, en], ...]}; an empty list removes the recording. Returns an error text or None."""
    for rid, rows in changes.items():
        if any("|" in x or "\n" in x or not x.strip() for row in rows for x in row):
            return "%s: a field is empty or contains | or a line break" % rid
    old = txt.read_bytes()
    out, skip = [], False  # only the rows of changed recordings are replaced; comments and blank lines stay
    for raw in old.decode("utf-8").splitlines():
        line = raw.strip()
        if line.startswith("=="):
            rid = parts(line)[0]
            skip = rid in changes
            if skip:
                if changes[rid]:
                    out += [raw] + [" | ".join(x.strip() for x in row) for row in changes[rid]]
                continue
        if not (skip and line and not line.startswith("#")):
            out.append(raw)
    txt.write_bytes(("\r\n".join(out) + "\r\n").encode("utf-8"))
    r = subprocess.run([sys.executable, str(TOOLS / "build_lines.py")], capture_output=True, text=True, errors="replace")
    if r.returncode:
        txt.write_bytes(old)
        return (r.stderr.strip().splitlines() or ["build failed"])[-1]
    return None


PAGE = """<!DOCTYPE html>
<meta charset="utf-8">
<title>Edit subtitles: VOICE</title>
<style>
:root { color-scheme: light dark; }
body { font: 15px/1.45 system-ui, sans-serif; margin: 0 auto; max-width: 1300px; padding: 0 16px 60px; }
header { position: sticky; top: 0; background: Canvas; padding: 8px 0; border-bottom: 1px solid #8886; }
#q { font: inherit; width: 60%; padding: 6px; }
#save { font: inherit; padding: 6px 18px; margin-left: 8px; }
nav a { margin-right: 10px; white-space: nowrap; font-size: 13px; }
h2 { margin: 28px 0 6px; scroll-margin-top: 140px; }
.rec { display: flex; gap: 10px; border-bottom: 1px solid #8884; padding: 6px 0; }
.info { width: 240px; flex: none; }
.rows { flex: 1; }
.row { display: flex; gap: 6px; margin-bottom: 4px; }
.row input { width: 60px; font: inherit; align-self: flex-start; }
textarea { flex: 1; font: inherit; field-sizing: content; min-height: 1.5em; resize: vertical; }
.changed { background: #c8900022; }
small { opacity: .6; }
audio { width: 230px; height: 28px; display: block; }
</style>
<header><input id="q" placeholder="Search Russian, English or file name"><button id="save">Save</button>
<span id="status"></span><nav></nav></header>
<main></main>
<script>
const DATA = JSON_DATA;
const changed = new Set(), main = document.querySelector("main"), nav = document.querySelector("nav");
const el = (tag, props, ...kids) => { const n = Object.assign(document.createElement(tag), props); n.append(...kids); return n; };

function mark(rec) { changed.add(rec); rec.classList.add("changed"); status.textContent = changed.size + " unsaved"; }

function row(rec, [t, ru, en]) {
  const r = el("div", { className: "row" },
    el("input", { value: t, title: "start, seconds" }),
    el("textarea", { value: ru, lang: "ru" }), el("textarea", { value: en, lang: "en" }),
    el("button", { textContent: "+", title: "add a line below", onclick: () => { r.after(row(rec, ["", "", ""])); mark(rec); } }),
    el("button", { textContent: "\\u00d7", title: "remove this line (no lines = no subtitle)", onclick: () => { r.remove(); mark(rec); } }));
  r.oninput = () => mark(rec);
  return r;
}

let section, folder;
for (const d of DATA) {
  if (d.folder !== folder) {
    folder = d.folder;
    section = el("section", {}, el("h2", { id: folder, textContent: folder }));
    main.append(section);
    nav.append(el("a", { href: "#" + folder, textContent: folder }), " ");
  }
  const rows = el("div", { className: "rows" });
  const rec = el("div", { className: "rec" },
    el("div", { className: "info" }, el("small", { textContent: d.name }),
      el("audio", { controls: true, preload: "none", src: "audio/" + d.id })), rows);
  rec.id_ = d.id;
  rows.append(...d.lines.map(l => row(rec, l)));
  section.append(rec);
}

q.oninput = () => {
  const s = q.value.toLowerCase();
  for (const sec of main.children) {
    let any = false;
    for (const rec of sec.querySelectorAll(".rec")) {
      const text = [rec.querySelector("small").textContent, ...[...rec.querySelectorAll("textarea")].map(a => a.value)];
      rec.hidden = !text.join(" ").toLowerCase().includes(s);
      any = any || !rec.hidden;
    }
    sec.hidden = !any;
  }
};

save.onclick = async () => {
  const changes = {};
  for (const rec of changed)
    changes[rec.id_] = [...rec.querySelectorAll(".row")].map(r => [...r.querySelectorAll("input, textarea")].map(f => f.value));
  status.textContent = "Saving...";
  try {
    const res = await (await fetch("save", { method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify(changes) })).json();
    if (res.error) { status.textContent = "NOT saved: " + res.error; return; }
    for (const rec of changed) rec.classList.remove("changed");
    changed.clear();
    status.textContent = "Saved and built. Restart the game to see it.";
  } catch (e) { status.textContent = "NOT saved: is edit_lines.py still running?"; }
};
onbeforeunload = e => { if (changed.size) e.preventDefault(); };
</script>"""


def main():
    voice = sys.argv[1]
    txt = TOOLS / "lines" / (voice + ".txt")
    assert txt.is_file(), "no such file: %s" % txt

    def recordings():
        for header, lines in read_blocks(txt)[1]:
            rid, path, origin = parts(header)
            folder, name = path.split("/", 2)[2].rsplit("/", 1)
            yield {"id": rid, "folder": folder, "name": name, "lines": lines}, sounds(origin) / "characters_voice" / (path + ".ogg")

    class Handler(http.server.BaseHTTPRequestHandler):
        def reply(self, body, kind, code=200):
            self.send_response(code)
            self.send_header("Content-Type", kind)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def local(self):  # refuses pages of other sites that point a name at 127.0.0.1
            return self.headers.get("Host") in ("127.0.0.1:%d" % PORT, "localhost:%d" % PORT)

        def do_GET(self):
            if not self.local():
                return self.reply(b"", "text/plain", 403)
            if self.path == "/":
                data = json.dumps([d for d, _ in recordings()]).replace("<", "\\u003c")
                page = PAGE.replace("VOICE", html.escape(voice)).replace("JSON_DATA", data)
                return self.reply(page.encode("utf-8"), "text/html; charset=utf-8")
            for d, ogg in recordings():
                if self.path == "/audio/" + d["id"]:
                    return self.reply(ogg.read_bytes(), "audio/ogg")
            self.reply(b"", "text/plain", 404)

        def do_POST(self):
            # a JSON content type can't be sent by another site's page without permission
            if not (self.local() and self.path == "/save" and self.headers.get("Content-Type") == "application/json"):
                return self.reply(b"", "text/plain", 403)
            changes = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
            self.reply(json.dumps({"error": save(txt, changes)}).encode(), "application/json")

        def log_message(self, *args):
            pass

    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    url = "http://127.0.0.1:%d/" % PORT
    print("Editing %s at %s  (Ctrl+C stops it)" % (txt.name, url), flush=True)
    if "--no-browser" not in sys.argv:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


main()
