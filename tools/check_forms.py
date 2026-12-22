"""形の記述を直したのに tools/forms/build.py を回し忘れたものを見つける(Architecture.md 10.19節)。"""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "forms"))

import build


def main():
    wanted = set(build.ids())
    stale = []
    for card_id in sorted(wanted):
        path = build.FORM_DIR / (card_id + ".tres")
        built = path.read_text(encoding="utf8") if path.exists() else ""
        found = re.search(r'^source_hash = "(\w+)"', built, re.M)
        if not found or found[1] != build.source_hash(card_id):
            stale.append(card_id)
    orphans = sorted(p.stem for p in build.FORM_DIR.glob("*.tres") if p.stem not in wanted)
    if stale:
        print("作り直していない形: %s" % " ".join(stale))
        print("  python tools/forms/build.py %s" % " ".join(stale))
    if orphans:
        print("記述の無い形: %s(data/hourglass_forms/ から消す)" % " ".join(orphans))
    if stale or orphans:
        return 1
    print("ok (%d 種)" % len(wanted))
    return 0


if __name__ == "__main__":
    sys.exit(main())
