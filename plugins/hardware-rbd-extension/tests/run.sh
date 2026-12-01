#!/bin/sh
# Self-tests of the plugin scripts (no KiCad, no Firefox needed).
set -e
cd "$(dirname "$0")/../scripts"
python3 -I strip_exif.py --self-test
python3 -I -c "
import sys; sys.path.insert(0, '.')
from sexp import parse, dump, kid, prop_val
t = parse('(symbol (property \"Reference\" \"R1\") (at 1 2 0))')
assert prop_val(t, 'Reference') == 'R1' and kid(t, 'at')[1:] == ['1', '2', '0']
assert parse(dump(t)) == t
print('sexp OK')"
python3 -I -c "import ast; ast.parse(open('html2pdf.py').read()); print('html2pdf parses')"
