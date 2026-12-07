#!/usr/bin/env python3
# Copyright 2026 Leo Cheng
# SPDX-License-Identifier: Apache-2.0
"""Check the properties of the documentation site that a reader can see but a
compiler cannot: the five required pages and their navigation, complete
translations, bespoke scrollbars, the material rules the design follows, and an
API reference that still matches the source.

Run from the repository root: python3 scripts/check_site.py
"""

import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
PAGES = ["index.html", "guide.html", "api.html"]
CSS = DOCS / "styles" / "stucco.css"

problems = []


def fail(message):
    problems.append(message)


def read(path):
    return path.read_text(encoding="utf-8")


def check_pages():
    for name in PAGES:
        path = DOCS / name
        if not path.is_file():
            fail(f"{name}: missing")
            continue
        text = read(path)
        if '<html lang="en">' not in text:
            fail(f"{name}: must ship as English (`<html lang=\"en\">`)")
        if 'rel="icon"' not in text:
            fail(f"{name}: no favicon")
        if "./styles/stucco.css" not in text:
            fail(f"{name}: does not load the site stylesheet")
        if "./assets/logo.svg" not in text:
            fail(f"{name}: header does not carry the logo")
        if "github.com/moonbitstack/moonsurf" not in text:
            fail(f"{name}: no link back to the repository")
        if 'class="stele"' not in text:
            fail(f"{name}: no primary navigation")
        if name != "index.html" and "./index.html" not in text and 'href="./"' not in text:
            fail(f"{name}: cannot return to the home page")

    home = read(DOCS / "index.html")
    for piece in ("id=\"svg-stage\"", "id=\"tty-stage\"", "engine/moonsurf.js"):
        if piece not in home:
            fail(f"index.html: live bench is incomplete (missing {piece})")
    if home.count("data-specimen=") < 6:
        fail("index.html: the specimen wall lost one of its plates")
    if "render_specimen" not in home:
        fail("index.html: specimens are not drawn by the compiled engine")

    guide = read(DOCS / "guide.html")
    blocks = len(re.findall(r'<pre[^>]*data-lang="mbt"', guide))
    if blocks < 4:
        fail(f"guide.html: expected at least four MoonBit blocks, found {blocks}")

    api = read(DOCS / "api.html")
    if 'id="lexicon-filter"' not in api:
        fail("api.html: no filter field")
    if api.count('class="decl"') < 100:
        fail("api.html: the declaration list looks truncated")
    if api.count('<details class="ashlar"') < 5:
        fail("api.html: packages must stay folded, or the page grows past 30,000 px")


def check_translations():
    for name in PAGES:
        text = read(DOCS / name)
        for match in re.finditer(r"<[^>]*>", text):
            tag = match.group(0)
            has_en = "data-en=" in tag
            has_zh = "data-zh=" in tag
            if has_en != has_zh:
                fail(f"{name}: attribute pair is half translated: {tag[:90]}")


def check_css():
    css = read(CSS)
    if "@supports not selector(::-webkit-scrollbar)" not in css:
        fail("stucco.css: no fallback scrollbar block")
    # The standard properties disable ::-webkit-scrollbar in Chrome, so they may
    # only appear inside the fallback block.
    fallback_at = css.index("@supports not selector(::-webkit-scrollbar)")
    depth = 0
    fallback_end = fallback_at
    for index in range(css.index("{", fallback_at), len(css)):
        if css[index] == "{":
            depth += 1
        elif css[index] == "}":
            depth -= 1
            if depth == 0:
                fallback_end = index
                break
    outside = css[:fallback_at] + css[fallback_end:]
    for prop in ("scrollbar-width", "scrollbar-color"):
        if prop in outside:
            fail(f"stucco.css: `{prop}` outside the fallback block")

    # A colour bar on one side must not be rounded: the radius bends it.
    for block in re.findall(r"\{[^{}]*\}", css):
        rounded = re.search(r"border-radius:\s*(?!0)", block)
        side = re.search(
            r"border-(?:left|right|top|bottom)\s*:\s*([^;}]+)", block
        )
        if rounded and side and side.group(1).strip() not in ("0", "none"):
            fail(f"stucco.css: single-side border with a radius: {block[:80]}")

    if "user-select: none" not in css:
        fail("stucco.css: non-interactive text is selectable")
    if "user-select: text" not in css:
        fail("stucco.css: code cannot be selected")
    if "-webkit-user-drag: none" not in css:
        fail("stucco.css: images can be ghost-dragged")
    if "font-variant-ligatures: no-contextual" not in css:
        fail("stucco.css: code ligatures are on")
    if "@media (prefers-reduced-motion: reduce)" not in css:
        fail("stucco.css: no reduced-motion branch")


def check_no_emoji():
    emoji = re.compile("[\U0001F300-\U0001FAFF\U00002600-\U000027BF]")
    for path in [DOCS / name for name in PAGES]:
        for number, line in enumerate(read(path).splitlines(), 1):
            if emoji.search(line):
                fail(f"{path.name}:{number}: emoji in the page text")


def check_generated_api():
    before = read(DOCS / "api.html")
    index_before = read(DOCS / "index.html")
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run([sys.executable, "scripts/gen_api.py"], cwd=ROOT, check=True,
                       capture_output=True)
        after = read(DOCS / "api.html")
        index_after = read(DOCS / "index.html")
        if before != after:
            fail("api.html: not regenerated after the last interface change")
        if index_before != index_after:
            fail("index.html: its generated figures are stale")
        if after != before:
            (DOCS / "api.html").write_text(before, encoding="utf-8", newline="\n")
        if index_after != index_before:
            (DOCS / "index.html").write_text(index_before, encoding="utf-8", newline="\n")


def main():
    check_pages()
    check_translations()
    check_css()
    check_no_emoji()
    check_generated_api()
    if problems:
        for problem in problems:
            print(f"site: {problem}")
        return 1
    print(f"site: {len(PAGES)} pages, translations, material rules and generated reference agree")
    return 0


if __name__ == "__main__":
    sys.exit(main())
