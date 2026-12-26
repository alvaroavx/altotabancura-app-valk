#!/usr/bin/env python3
"""Resume únicamente números de línea y rangos de scripts; no incluye respuestas HTTP."""
import collections
import html
import json
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
output = pathlib.Path(sys.argv[2])
project = pathlib.Path(__file__).resolve().parents[2]
php = collections.defaultdict(dict)
for file in (root / 'php').glob('*.json'):
    for name, lines in json.loads(file.read_text()).items():
        prefix = '/var/www/html/'
        if not name.startswith(prefix):
            continue
        name = name[len(prefix):]
        if not name.endswith('.php') or name.startswith(('vendor/', 'cache/')) or name == 'valk/mu/cXLSXWriter.php':
            continue
        for line, status in lines.items():
            php[name][int(line)] = max(php[name].get(int(line), -1), int(status))

js = collections.defaultdict(dict)
for file in (root / 'js').glob('*.json'):
    for entry in json.loads(file.read_text()):
        name = entry['path']
        for fn in entry['functions']:
            key = (fn['start'], fn['end'])
            js[name][key] = max(js[name].get(key, 0), fn['count'])

rows = []
covered = total = 0
for name, lines in sorted(php.items()):
    executable = {line: value for line, value in lines.items() if value in (-1, 1)}
    hit = sum(value == 1 for value in executable.values())
    covered += hit; total += len(executable)
    missed = ', '.join(map(str, sorted(line for line, value in executable.items() if value == -1)))
    rows.append(f'<tr><td>{html.escape(name)}</td><td>{hit}/{len(executable)}</td><td>{html.escape(missed)}</td></tr>')
jsrows = []
js_total = js_covered = 0
for name in sorted(js):
    hits = sum(count > 0 for count in js[name].values())
    js_covered += hits; js_total += len(js[name])
    jsrows.append(f'<tr><td>{html.escape(name)}</td><td>{hits}/{len(js[name])}</td></tr>')
percent = 100 * covered / total if total else 0
if not total or not js_total:
    raise SystemExit('Cobertura incompleta: no se observaron líneas PHP o funciones JavaScript.')
own_php = set()
for folder in ('gate', 'valk'):
    own_php.update(p.relative_to(project / 'src').as_posix() for p in (project / 'src' / folder).rglob('*.php'))
own_php.add('index.php')
own_php.discard('valk/mu/cXLSXWriter.php')
not_loaded = sorted(own_php - php.keys())
missing_html = ''.join(f'<li>{html.escape(name)}</li>' for name in not_loaded)
output.mkdir(parents=True, exist_ok=True)
report = ('<!doctype html><meta charset="utf-8"><title>Cobertura local</title>'
          '<h1>Cobertura local</h1><p>PHP: líneas instrumentadas en archivos cargados: '
          f'{covered}/{total} ({percent:.1f} %). No incluye archivos PHP no cargados; no es cobertura global.</p>'
          '<table><tr><th>Archivo PHP</th><th>Líneas</th><th>Líneas no ejecutadas</th></tr>' + ''.join(rows) + '</table>'
          f'<details><summary>PHP no cargado: {len(not_loaded)} archivos</summary><ul>{missing_html}</ul></details>'
          '<h2>JavaScript: funciones V8 de scripts cargados</h2><p>Funciones ejecutadas/observadas; los bundles no se atribuyen a fuentes originales y faltan archivos no cargados.</p>'
          '<table><tr><th>Script</th><th>Funciones</th></tr>' + ''.join(jsrows) + '</table>')
(output / 'index.html').write_text(report, encoding='utf8')
print(f'PHP (archivos cargados): {covered}/{total} líneas ({percent:.1f} %); archivos: {len(rows)}; no cargados: {len(not_loaded)}')
print(f'JS: {js_covered}/{js_total} funciones observadas ejecutadas ({100*js_covered/js_total if js_total else 0:.1f} %), {len(jsrows)} scripts; no es cobertura global de fuentes.')
print(f'Reporte: {output / "index.html"}')
