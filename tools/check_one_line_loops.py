#!/usr/bin/env python3
"""Finds one-line loops in GDScript that do more, more often, than was meant:

    for i in 8: line.append(point(i)); s.tube(line, 0.1, "rope")

Everything after the colon belongs to the loop, so that draws eight tubes, each a bit longer than the last. (Two yurts cost
119,000 triangles each that way.) A statement that comes after another in such a loop and hasn't the loop's own variable in it, nor
anything the loop worked out, is probably meant to come after it: put it on a line of its own.

And one-line ifs with another if in them and an else on the next line: the else goes with the second one.

    python3 tools/check_one_line_loops.py [file.gd ...]        (without: everything git knows of)
"""
import re, subprocess, sys


def parts(text):
    """Cut at the semicolons that aren't inside brackets or quotes."""
    out, deep, quote, was = [], 0, '', 0
    for k, c in enumerate(text):
        if quote: quote = '' if c == quote and text[k - 1] != '\\' else quote
        elif c in '"\'': quote = c
        elif c in '([{': deep += 1
        elif c in ')]}': deep -= 1
        elif c == '#': text = text[:k]; break
        elif c == ';' and deep == 0: out.append(text[was:k].strip()); was = k + 1
    return out + [text[was:].strip()]


def look(path):
    found = []
    for n, line in enumerate(open(path, encoding='utf8', errors='replace'), 1):
        said = parts(line.strip())
        for k, part in enumerate(said):
            loops = list(re.finditer(r'(?:^|: )for (\w+)(?:: \w+)? in ', part))
            if not loops: continue
            name = loops[-1].group(1); rest = said[k + 1:]; mine = {name}; body = part[loops[-1].end():]; mine |= set(re.findall(r'\bvar (\w+)', body)); grows = set(re.findall(r'\b(\w+)\.(?:append|append_array|push_back)\(', body))
            if name.startswith('_') or re.search(r'\bawait\b', line): continue
            for q in rest:
                if re.search(r'^for ', q) or set(re.findall(r'^var (\w+)', q)): mine |= set(re.findall(r'^var (\w+)', q))
                if any(re.search(r'\b%s\b' % re.escape(m), q) for m in mine): grows |= set(re.findall(r'\b(\w+)\.(?:append|append_array|push_back)\(', q)) - mine; continue
                if any(re.search(r'\b%s\b(?!\[-1\]|\.size\(|\.back\()' % re.escape(g), q) for g in grows): found.append((n, name, q))
    return found


def ifs(path):
    """if a: x; if b: y      and on the next line an else (or elif): that belongs to the *second* if, not to the line."""
    found = []; lines = open(path, encoding='utf8', errors='replace').read().split('\n')
    for n, line in enumerate(lines[:-1]):
        after = lines[n + 1]; deep = len(line) - len(line.lstrip())
        if not re.match(r'\s*(elif\b|else\b)', after) or len(after) - len(after.lstrip()) != deep: continue
        said = parts(line.strip()); many = [q for k, q in enumerate(said) if re.match(r'(if|elif|else)\b', q) and k or re.search(r'^(?:if|elif|else)\b.*?: if ', q)]
        if re.match(r'\s*(if|elif)\b', line) and many: found.append((n + 1, many[-1]))
    return found


if __name__ == '__main__':
    files = sys.argv[1:] or subprocess.run(['git', 'ls-files', '-co', '--exclude-standard', '*.gd'], capture_output=True, text=True).stdout.split(); bad = 0
    for f in files:
        for n, name, q in look(f): bad += 1; print('%s:%d: in the loop over "%s", every time: %s' % (f, n, name, q[:110]))
    for f in files:
        for n, q in ifs(f): bad += 1; print('%s:%d: the else (or elif) below belongs to: %s' % (f, n, q[:110]))
    print('one-line loops: %s' % ('%d to look at' % bad if bad else 'ok')); sys.exit(1 if bad else 0)
