#!/usr/bin/env python3
"""Build index.html: a fresh copy of ../13-three-column/index.html with review.css and review.js injected and the
#95a-#95d hashes routed (python3 build.py). Edit review.css / review.js, never the built index.html."""
import os
here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, '..', '13-three-column', 'index.html')).read()
css = open(os.path.join(here, 'review.css')).read()
js = open(os.path.join(here, 'review.js')).read()
i = src.rindex('</style>')
src = src[:i] + css + src[i:]
mark = '/* ---------- routing ---------- */'
assert src.count(mark) == 1
src = src.replace(mark, js + '\n' + mark)
hook = "  const h = location.hash.slice(1);\n"
assert src.count(hook) == 1
src = src.replace(hook, hook + "  if (/^95[a-d]/.test(h)) { rcRoute(h); return; }\n")
src = src.replace('<title>Trismegistus — window layout</title>', '<title>Trismegistus — review console proposals (#95)</title>')
open(os.path.join(here, 'index.html'), 'w').write(src)
print('ok', len(src))
