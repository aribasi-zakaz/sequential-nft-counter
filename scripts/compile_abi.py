#!/usr/bin/env python3
# Compile SequentialNFT with solc and write ABI, bin, and a summary file.
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONTRACT = ROOT / 'contracts' / 'SequentialNFT.sol'
DEFAULT_OUT = ROOT / 'build'


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description='Compile SequentialNFT with solc.')
    parser.add_argument('--solc', default='solc', help='solc executable to run')
    parser.add_argument('--out', default=str(DEFAULT_OUT), help='output directory')
    return parser.parse_args(argv)


def run_solc(solc: str, flag: str) -> str:
    result = subprocess.run([solc, flag, str(CONTRACT)], capture_output=True, text=True)
    if result.returncode != 0:
        sys.stderr.write(result.stderr)
        raise SystemExit(result.returncode)
    return result.stdout


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    solc = shutil.which(args.solc)
    if solc is None:
        print(f'solc not found: {args.solc}', file=sys.stderr)
        return 2

    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)

    bin_text = run_solc(solc, '--bin')
    abi_text = run_solc(solc, '--abi')

    (out_dir / 'SequentialNFT.bin').write_text(bin_text, encoding='utf-8')
    (out_dir / 'SequentialNFT.abi').write_text(abi_text, encoding='utf-8')
    summary = {'contract': 'SequentialNFT', 'source': str(CONTRACT.relative_to(ROOT))}
    (out_dir / 'summary.json').write_text(json.dumps(summary, indent=2) + '\n', encoding='utf-8')
    print(f'wrote artifacts to {out_dir}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
