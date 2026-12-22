"""Run Flutter analysis, accepting only known diagnostics from 8a0fd8b."""
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path


def check(output, status):
    baseline = Counter(Path(__file__).with_name('analyzer-baseline.txt').read_text().splitlines())
    diagnostics = Counter(
        re.sub(r':\d+:\d+ •', ' •', line.strip())
        for line in output.splitlines() if ' • ' in line
    )
    added = diagnostics - baseline
    if added:
        print('New diagnostics', *added.elements(), sep='\n')
        return 1
    if status == 0:
        return 0
    # A missing summary, a tool crash or a partially parsed report must fail CI.
    summary = re.search(r'(\d+) issues? found\.', output)
    return int(status != 1 or not summary or int(summary[1]) != sum(diagnostics.values()) or not diagnostics)


if __name__ == '__main__':
    result = subprocess.run(['flutter', 'analyze', '--no-pub'], text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    print(result.stdout)
    sys.exit(check(result.stdout, result.returncode))
