"""Copies the approved games (decision 17 in docs/STATUS.md) into the site, as site/games/<slug>/index.html.

Each game is still made in design/ (its source, data and build script stay there). This script runs the
game's own build when it has one, adds a "back to the site" link, and writes the result into the site.
Run it after every change to a game:

    python3 tools/build-games.py
"""
import pathlib, re, subprocess, sys

root = pathlib.Path(__file__).resolve().parents[1]
out = root / 'site' / 'games'

# slug, source folder, and where the back link goes: (text to find, 'after' or 'before', extra style)
GAMES = [
    ('descent', 'design/round4/game', ('<section class="menu" id="menuStart" aria-label="התחלה">', 'after', '')),
    ('school', 'design/games/school', ('<section class="menu" id="menu" aria-label="שיעורים">', 'after', '')),
    ('fresh-snow', 'design/games/powder-touch', ('<div class="row kind" id="scenes" role="group" aria-label="איפה">', 'after', 'min-height:40px')),
    ('snowball', 'design/games/snowball', ('<section class="menu" id="menuStart" aria-label="התחלה">', 'after', '')),
    ('merge', 'design/games/merge', ('<div class="row"><button id="undo"', 'inside-row', '')),
]

STYLE = '<link rel="stylesheet" href="../../css/fonts.css">\n<link rel="stylesheet" href="../../css/enamel-games.css">\n'
# The games were drawn in the first design's fonts and colours (design/, kept as they were made). The site shows them in
# Enamel (22.12.2026): the same drawing with the new fonts and palette here, the menus and signs in css/enamel-games.css.
SKIN = [('"Karantina","Arial Narrow",sans-serif', '"Gudi Display","Gudi Text",system-ui,sans-serif'), ('Karantina', '"Gudi Display"'),
        ('"IBM Plex Sans Hebrew"', '"Gudi Text"'), ('IBM Plex Sans Hebrew', 'Gudi Text'),
        ('#13233A', '#0A1F26'), ('#F4B942', '#FFC02E'), ('#1F5FC4', '#1B5FC9'), ('#D1342B', '#C92A23'), ('#198549', '#148046'),
        ('#4B5A6F', '#3F5A61'), ('#CBD5DF', '#C5D4D2'), ('#0D1522', '#07222A'), ('#16263A', '#07222A'), ('#25405E', '#0E3B45'),
        ('#2E4E70', '#16525C'), ('#2C4A6C', '#14606A'), ('rgba(19,35,58,', 'rgba(11,56,64,'), ('rgba(13,21,34,', 'rgba(7,34,42,')]


def skin(html):
    html = re.sub(r'<link rel="(?:preconnect|stylesheet)" href="https://fonts\.googleapis[^>]*>\n?', '', html)
    for a, b in SKIN:
        html = html.replace(a, b)
    return html.replace('""Gudi', '"Gudi').replace('Display""', 'Display"')


HEAD = ('<!doctype html>\n<html lang="he" dir="rtl">\n<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">\n'
        '<meta name="theme-color" content="#0B3840">\n'
        '<link rel="icon" href="../../favicon-32.png" type="image/png" sizes="32x32">\n'
        '<link rel="icon" href="../../favicon.svg" type="image/svg+xml">\n'
        '<link rel="apple-touch-icon" href="../../apple-touch-icon.png">\n'
        '{search}'
        '<style>[hidden]{{display:none!important}}</style>\n'
        '<script src="../../js/i18n.js" data-base="../../i18n/" data-file="game-{key}"></script>\n'
        '<script src="../../js/prefs.js"></script>\n'
        '<script src="../../js/telemetry.js" data-game="{key}"></script>\n')
LINK = '<a class="back-site" href="../../#games" style="{style}" data-i18n="game.{key}.back_to_games">→ לכל המשחקים</a>'
# the language file of each game (tools/build-site-strings.py): game.<key>.* in i18n/strings.json
KEYS = {'fresh-snow': 'fresh'}
# labels for screen readers written in Hebrew in the sources (design/): the language file translates them
LABELS = {
    'descent': [('<section class="menu" id="menuStart" aria-label="התחלה">', 'game.descent.menu_start_label'),
                ('<section class="menu" id="menuEnd" aria-label="תוצאה" hidden>', 'game.descent.menu_end_label')],
    'school': [('<section class="menu" id="menu" aria-label="שיעורים">', 'game.school.lessons_label')],
    'fresh-snow': [('<div class="row kind" id="scenes" role="group" aria-label="איפה">', 'game.fresh.scenes_label')],
    'snowball': [('<section class="menu" id="menuStart" aria-label="התחלה">', 'game.snowball.menu_start_label'),
                 ('<section class="menu" id="menuEnd" aria-label="תוצאה" hidden>', 'game.snowball.menu_end_label')],
}


SITE = 'https://gudauri-ski-trip.vercel.app'


def search_links(slug):
    """canonical and hreflang for search engines (1.11.2026): the plain address is the x-default and the canonical, and each
    language has its own address, ?lang=xx (js/i18n.js points the canonical of those at themselves). Same as tools/build-sitemap.py."""
    url = f'{SITE}/games/{slug}/'
    alt = ''.join(f'<link rel="alternate" hreflang="{l}" href="{url}?lang={l}">\n' for l in ('he', 'en', 'ru', 'ka'))
    return f'<link rel="canonical" href="{url}">\n{alt}<link rel="alternate" hreflang="x-default" href="{url}">\n'


def build(slug, src, place):
    folder = root / src
    if (folder / 'build.py').exists():
        subprocess.run([sys.executable, 'build.py'], cwd=folder, check=True, stdout=subprocess.DEVNULL)
    html = skin((folder / 'index.html').read_text())
    find, how, style = place
    assert html.count(find) == 1, f'{slug}: the anchor for the back link was not found once'
    key = KEYS.get(slug, slug)
    link = LINK.format(style=style, key=key)
    if how == 'after':
        html = html.replace(find, find + '\n  ' + link)
    else:  # the first thing inside a row of buttons
        html = html.replace(find, find.replace('<div class="row">', '<div class="row">' + link))
    for tag, k in LABELS.get(slug, []):
        assert html.count(tag) == 1, f'{slug}: {tag} was not found once'
        html = html.replace(tag, tag[:-1] + f' data-i18n-attr="aria-label:{k}">')
    # a full document head: the games were written for the artifact viewer, which adds these itself
    html = HEAD.format(key=key, search=search_links(slug)) + html
    # the link's style goes right after the page's own styles, so the title stays in the first lines
    i = html.rindex('</style>') + 8  # after the game's own style, so the Enamel layer wins
    html = html[:i] + '\n' + STYLE.rstrip() + html[i:]
    dest = out / slug
    dest.mkdir(parents=True, exist_ok=True)
    # the game's own script goes into a file next to the page (R-3): the site's content security policy runs no
    # script written inside a page. The sources in design/ keep it inline, for the artifact viewer.
    inline = re.findall(r'<script>(.*?)</script>', html, flags=re.S)
    assert len(inline) == 1, f'{slug}: expected one inline script, found {len(inline)}'
    html = html.replace('<script>' + inline[0] + '</script>', '<script src="game.js"></script>')
    (dest / 'game.js').write_text(inline[0].strip('\n') + '\n')
    (dest / 'index.html').write_text(html)
    print(f'{slug}: {len(html) // 1024} KB')


if __name__ == '__main__':
    for g in GAMES:
        build(*g)
