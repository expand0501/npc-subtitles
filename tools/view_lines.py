"""Make a readable page of one voice set's texts, with a player for each recording.

Usage: python view_lines.py <voice set>     (from any folder)
Writes reports\\npcsub_<voice set>.html in the workspace. Edit the texts in tools/lines/<voice set>.txt, not the page.
"""
import html, json, os, pathlib, sys

from_dir = pathlib.Path(__file__).resolve().parent
ws = from_dir.parents[2]
ORIGINS = {"ce": ws / "mods/campfire-expanded/src/gamedata/sounds", "vanilla": ws / "external/unpacked/sounds_voices/sounds"}


def sounds(origin):
    """The sounds folder of a header origin: ce, vanilla or a voice mod's name, maybe followed by @<ms>."""
    mod = origin.rsplit("@", 1)[0]
    if mod in ORIGINS:
        return ORIGINS[mod]
    mo2 = json.loads((ws / "workspace.paths.json").read_text(encoding="utf-8-sig"))["mo2"]
    return pathlib.Path(mo2) / "mods" / mod / "gamedata" / "sounds"

voice = sys.argv[1]
groups = {}  # folder -> [(name, origin, ogg, lines)]
for raw in open(from_dir / "lines" / (voice + ".txt"), encoding="utf-8"):
    line = raw.strip()
    if not line or line.startswith("#"):
        continue
    if line.startswith("=="):
        _, path, origin = [x.strip() for x in line[2:].split("|")]
        folder, name = path.split("/", 2)[2].rsplit("/", 1)  # without human/<voice set>/
        ogg = sounds(origin) / "characters_voice" / (path + ".ogg")
        lines = []
        groups.setdefault(folder, []).append((name, origin, ogg, lines))
    else:
        lines.append([x.strip() for x in line.split(" | ")])

out_dir = ws / "reports"
out_dir.mkdir(exist_ok=True)
e = html.escape
page = ["""<!DOCTYPE html>
<meta charset="utf-8">
<title>NPC Subtitles: %s</title>
<style>
:root { color-scheme: light dark; }
body { font: 15px/1.45 system-ui, sans-serif; margin: 0 auto; max-width: 1200px; padding: 0 16px 60px; }
header { position: sticky; top: 0; background: Canvas; padding: 8px 0; border-bottom: 1px solid #8886; }
header input { font: inherit; width: 100%%; box-sizing: border-box; padding: 6px; }
nav a { margin-right: 10px; white-space: nowrap; font-size: 13px; }
h2 { margin: 28px 0 6px; scroll-margin-top: 140px; }
table { width: 100%%; border-collapse: collapse; table-layout: fixed; }
td, th { border-bottom: 1px solid #8884; padding: 5px 8px; vertical-align: top; text-align: left; }
th:first-child { width: 250px; }
small { opacity: .6; }
audio { width: 230px; height: 28px; display: block; }
p { margin: 0 0 3px; }
</style>
<header><input id="q" placeholder="Search Russian, English or file name"><nav>""" % e(voice)]
page += ['<a href="#%s">%s (%d)</a> ' % (e(f), e(f), len(r)) for f, r in groups.items()]
page.append("</nav></header>")
for folder, recs in groups.items():
    page.append('<section><h2 id="%s">%s</h2><table><tr><th>Recording</th><th>Russian</th><th>English</th></tr>'
                % (e(folder), e(folder)))
    for name, origin, ogg, lines in recs:
        src = pathlib.Path(os.path.relpath(ogg, out_dir)).as_posix()
        timed = len(lines) > 1
        ru = "".join("<p>%s%s</p>" % ("<small>%ss </small>" % e(t) if timed else "", e(r)) for t, r, _ in lines)
        en = "".join("<p>%s</p>" % e(x) for _, _, x in lines)
        page.append('<tr><td><small>%s%s</small><audio controls preload="none" src="%s"></audio></td><td>%s</td><td>%s</td></tr>'
                    % (e(name), " (Campfire Expanded)" if origin == "ce" else "", e(src), ru, en))
    page.append("</table></section>")
page.append("""<script>
q.oninput = () => {
  const s = q.value.toLowerCase();
  for (const sec of document.querySelectorAll("section")) {
    let any = false;
    for (const tr of [...sec.querySelectorAll("tr")].slice(1)) {
      tr.hidden = !tr.textContent.toLowerCase().includes(s);
      any = any || !tr.hidden;
    }
    sec.hidden = !any;
  }
};
</script>""")
out = out_dir / ("npcsub_%s.html" % voice)
out.write_text("\n".join(page), encoding="utf-8")
print(out, sum(len(r) for r in groups.values()), "recordings")
