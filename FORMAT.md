# Community chart format

The editor and other tools can exchange a chart without the original photo or a database. Open [Irises](assets/irises.json) for a complete example or try the small chart below. A chart can reveal the subject of the photo. Use synthetic data for public bug reports.

## A four-cell example

Save this as `sample.json` in UTF-8 and choose **Import a Community backup**. The first row contains a completed white stitch followed by a blank. The second row contains a black stitch and an unfinished white stitch.

```json
{
  "kind": "pattern",
  "w": 2, "h": 2, "ct": 14,
  "threads": [
    ["DMC", "B5200", "Snow white", "#ffffff"],
    ["DMC", "310", "Black", "#000000"]
  ],
  "cells": "AQACAQ==",
  "done": "AQAAAA==",
  "catalog": 1, "total": 3, "completed": 1, "colors": 2
}
```

## Reading a backup

Community accepts a UTF-8 JSON object up to 2,000,000 bytes. It creates a new project on import. Code that writes backups should follow these constraints.

| Key | Meaning |
| --- | --- |
| `kind`, `catalog` | Community writes `"pattern"` and `1`. |
| `w`, `h` | Integers from 1 through 500 on import. Photo generation has a separate width limit of 240. |
| `ct` | Fabric count in stitches per inch. Allowed values are 11, 14, 16, 18, 20 and 22. |
| `threads` | 1–48 entries. Each has a maker (DMC or Anchor), a code as text, a display name and a color in `#RRGGBB` notation. Maker and code together must be unique. |
| `cells` | Base64 for exactly `w * h` bytes, left to right and top to bottom. Zero is blank. Values 1 through the palette length are one-based thread indices. |
| `done` | The same length and order as `cells`, also Base64. One means complete and zero means unfinished. A blank cell must be zero. |
| `total`, `completed`, `colors` | Derived counts of nonblank cells, marked cells and distinct thread indices used. Recompute from the arrays when reading. |
| `thumb` | Optional Base64-encoded PNG preview, at most 180 pixels on the longest side in Community exports. |

## Check the included chart without installing Flutter

Run the following Python 3 snippet from the repository root. It counts stitches from the two arrays and ignores any summary fields. The expected output is `5400 stitches, 0 complete, 28 colors`.

```python
import base64
import json
from pathlib import Path

chart = json.loads(Path("assets/irises.json").read_text(encoding="utf-8"))
cells = base64.b64decode(chart["cells"], validate=True)
done = base64.b64decode(chart["done"], validate=True)
assert len(cells) == len(done) == chart["w"] * chart["h"]
assert max(cells) <= len(chart["threads"])
assert all(mark in (0, 1) and (cell or not mark) for cell, mark in zip(cells, done))
print(f"{len(cells) - cells.count(0)} stitches, {sum(done)} complete, {len(set(cells) - {0})} colors")
```

See [Pattern.read and Pattern.pack](lib/pattern.dart) for the Dart implementation and [the tests](test/pattern_test.dart) for checks on invalid indices, progress and round trips. The [mobile importer](lib/main.dart) enforces the 48-thread limit.
