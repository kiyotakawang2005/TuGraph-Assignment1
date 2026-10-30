"""只用标准库检查数据，保留原文件；生成 UTF-8 无 BOM 导入副本。"""
import csv, hashlib, io, json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
report = {}
tables = {}
for name in ('person', 'movie', 'produce'):
    raw = (ROOT / f'{name}.csv').read_bytes()
    candidates = []
    for encoding in ('utf-8-sig', 'gb18030'):
        try:
            candidates.append((encoding, raw.decode(encoding, errors='strict')))
        except UnicodeDecodeError:
            pass
    if not candidates:
        raise ValueError(f'{name}: 无法严格解码')
    encoding, content = candidates[0]
    rows = list(csv.reader(io.StringIO(content)))
    metadata = rows[:2] if name != 'produce' else []
    data = rows[2:] if metadata else rows
    widths = sorted(set(map(len, data)))
    info = dict(sha256=hashlib.sha256(raw).hexdigest(), encoding=encoding,
                bom=raw.startswith(b'\xef\xbb\xbf'), rows=len(data), widths=widths,
                metadata=metadata)
    if metadata:
        fields = metadata[1]
        issues = []
        for line, row in enumerate(data, 3):
            if len(row) != len(fields):
                issues.append(dict(line=line, issue='column_count', value=row))
                continue
            for spec, value in zip(fields, row):
                if ':INT32' in spec and value:
                    try:
                        n = int(value)
                        assert -(2**31) <= n < 2**31
                    except (ValueError, AssertionError):
                        issues.append(dict(line=line, field=spec, value=value))
        ids = [r[0] for r in data]
        info.update(unique_ids=len(set(ids)), issues=issues)
    report[name] = info
    tables[name] = data
    (ROOT / 'data').mkdir(exist_ok=True)
    with (ROOT / 'data' / f'{name}.csv').open('w', encoding='utf-8', newline='') as f:
        csv.writer(f, lineterminator='\n').writerows(data)
persons = {r[0] for r in tables['person']}
movies = {r[0] for r in tables['movie']}
report['relations'] = dict(unique_pairs=len(set(map(tuple, tables['produce']))),
    missing_endpoints=[r for r in tables['produce'] if r[0] not in persons or r[1] not in movies])
report['total_vertices'] = len(persons) + len(movies)
(ROOT / 'logs' / 'data_check.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
print(json.dumps(report, ensure_ascii=False, indent=2))
