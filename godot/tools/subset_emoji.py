"""Cut the emoji and symbol fonts down to what the scripts use.

Run again after adding a new emoji or symbol to the game:
  pip install fonttools
  python tools/subset_emoji.py Twemoji.Mozilla.ttf NotoSansSymbols2-Regular.ttf
Full fonts: github.com/mozilla/twemoji-colr (releases)
and github.com/google/fonts (ofl/notosanssymbols2)

The colour font must be vector (COLR). Bitmap ones such as Noto Color Emoji
show in the desktop game but not in the web export.
"""
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

root = Path(__file__).resolve().parent.parent
used = set()
for f in (root / 'scripts').rglob('*.gd'):
    used |= set(f.read_text(encoding='utf-8'))
used = {ord(ch) for ch in used if ord(ch) > 0x7F}

def cut(src, out, wanted):
    font = TTFont(src)
    keep = wanted & set(font.getBestCmap())
    opts = subset.Options()
    opts.layout_features = ['*']
    s = subset.Subsetter(opts)
    s.populate(unicodes=keep)
    s.subset(font)
    font.save(root / 'fonts' / out)
    return keep


def cmap(name):
    return set(TTFont(root / 'fonts' / name).getBestCmap())


# joiner and emoji style selector are needed inside emoji sequences
emoji = cut(sys.argv[1], 'Twemoji.ttf', used | {0x200D, 0xFE0F})
base = cmap('Mitr-Medium.ttf') | cmap('NotoEmoji.ttf')
symbols = cut(sys.argv[2], 'NotoSymbols.ttf', used - emoji - base)

# anything no bundled font can draw would show as a box
have = emoji | symbols | base
missing = sorted(used - have - {0xFE0F, 0x200D})
print(len(emoji), 'emoji,', len(symbols), 'symbols kept')
print('no glyph:', ' '.join('U+%04X' % c for c in missing) or 'none')
