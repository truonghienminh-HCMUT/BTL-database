#!/usr/bin/env python3
"""Generate portable SSMS/SQLCMD scripts from modular SQL sources. Python 3, stdlib only."""
import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGETS = {
    '1a': ('database/run_1a_modular.sql', 'database/run_1a.sql'),
    'tests': ('database/tests/run_1a_tests.sql', 'database/tests/run_1a_tests_standalone.sql'),
    'all': ('database/run_all.sql', 'database/run_all_standalone.sql'),
}
INCLUDE = re.compile(r'^\s*:r\s+"\$\(ProjectRoot\)[\\/]([^"\r\n]+)"\s*$', re.I)
PROJECT = re.compile(r'^\s*:setvar\s+ProjectRoot\b', re.I)

def expand(rel, stack=()):
    p = (ROOT / rel).resolve()
    if ROOT not in p.parents:
        raise ValueError(f'Include outside project: {rel}')
    if p in stack:
        raise ValueError(f'Circular include: {rel}')
    if not p.is_file():
        raise FileNotFoundError(f'Missing required SQL file: {rel}')
    label = p.relative_to(ROOT).as_posix()
    result = [f'-- BEGIN {label}']
    for line in p.read_text(encoding='utf-8-sig').splitlines():
        if PROJECT.match(line):
            continue
        match = INCLUDE.match(line)
        if match:
            result.extend(expand(match.group(1).replace('\\', '/'), (*stack, p)))
        elif re.match(r'^\s*:r(?:\s|$)', line, re.I):
            raise ValueError(f'Unsupported include in {label}: {line}')
        else:
            result.append(line)
    result.extend([f'-- END {label}', ''])
    return result

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('target', choices=TARGETS)
    args = parser.parse_args()
    src, dst = TARGETS[args.target]
    try:
        body = '\n'.join([
            '-- GENERATED FILE: rebuild from modular sources with tools/build_sql.py.',
            '-- SSMS: Query > SQLCMD Mode; no ProjectRoot or external SQL includes required.',
            *expand(src),
        ]) + '\n'
        if '$(ProjectRoot)' in '\n'.join(x for x in body.splitlines() if not x.lstrip().startswith('--')):
            raise ValueError('Unresolved ProjectRoot reference')
        # Write only after all includes have been resolved successfully.
        (ROOT / dst).write_text(body, encoding='utf-8-sig')
        print(f'Generated {dst}')
    except (OSError, ValueError) as exc:
        print(f'ERROR: {exc}', file=sys.stderr)
        return 1
    return 0

if __name__ == '__main__':
    sys.exit(main())
