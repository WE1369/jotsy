"""Rebuild the title font from the OFL NotoSerifSC[wght].ttf with fontTools."""
import pathlib
import sys
from fontTools import subset

root=pathlib.Path(__file__).resolve().parent.parent
words = set(' ·0123456789，。、？！')
for page in (root/'lib').glob('*.dart'):
    words.update(c for c in page.read_text(encoding='utf-8') if 0x4e00<=ord(c)<=0x9fff)
subset.main([sys.argv[1], '--text='+''.join(sorted(words)), '--layout-features=*',
             '--output-file='+str(root/'assets/fonts/Song.ttf')])
