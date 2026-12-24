"""Makes ../PlatesData.lua: the nameplate gallery's styles that come from EllesmereUI profiles.

    python3 plates.py EUI_NAMEPLATES_DIR RETAIL_ELLESMEREUI_LUA FOREVER_ELLESMEREUI_LUA

EUI_NAMEPLATES_DIR is the installed EllesmereUINameplates (WoW Forever): its defaults are read only to leave out what a profile
has at the default (nothing of EUI's is copied), and its code to leave out keys this EUI does not know. The two .lua files are
the account's SavedVariables/EllesmereUI.lua from retail and from Forever. A profile is read as stored, then only what the
nameplates' look is made of is kept: no friendly plates, stacking, click area, debuff colour lists or EUI's own bookkeeping.
"""
import glob, json, os, re, sys

TOK = re.compile(r'\s*(?:--[^\n]*\n\s*)*(\[\[.*?\]\]|"(?:[^"\\]|\\.)*"|[{}\[\]=,;]|-?\d+\.?\d*(?:[eE][-+]?\d+)?|[A-Za-z_][A-Za-z0-9_]*)', re.S)


class Lua:
    """Reads Lua table constructors as SavedVariables write them."""
    def __init__(self, text, pos=0):
        self.t, self.p = text, pos

    def tok(self):
        m = TOK.match(self.t, self.p)
        if not m:
            raise ValueError('bad Lua at %d: %r' % (self.p, self.t[self.p:self.p + 40]))
        self.p = m.end()
        return m.group(1)

    def peek(self):
        m = TOK.match(self.t, self.p)
        return m.group(1) if m else None

    def val(self):
        t = self.tok()
        if t == '{':
            return self.table()
        if t.startswith('"'):
            return re.sub(r'\\(.)', lambda m: {'n': '\n', 't': '\t'}.get(m.group(1), m.group(1)), t[1:-1])
        if t.startswith('[['):
            return t[2:-2]
        if t in ('true', 'false'):
            return t == 'true'
        if t == 'nil':
            return None
        try:
            return int(t)
        except ValueError:
            return float(t)

    def table(self):
        d, i = {}, 1
        while True:
            t = self.peek()
            if t == '}':
                self.tok()
                return d
            if t == '[':
                self.tok()
                k = self.val()
                self.tok(), self.tok()  # ] =
                d[k] = self.val()
            else:
                save = self.p
                name = self.tok()
                if re.match(r'[A-Za-z_]', name) and name not in ('true', 'false', 'nil') and self.peek() == '=':
                    self.tok()
                    d[name] = self.val()
                else:
                    self.p = save
                    d[i] = self.val()
                    i += 1
            if self.peek() in (',', ';'):
                self.tok()


def saved(path):
    text = open(path, encoding='utf-8', errors='replace').read()
    out, p = {}, Lua(text)
    head = re.compile(r'\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*')
    while True:
        m = head.match(text, p.p)
        if not m:
            return out
        p.p = m.end()
        out[m.group(1)] = p.val()


def defaults(folder, forever):
    """EllesmereUINameplates' defaults as the Forever (or retail) client sees them."""
    s = open(os.path.join(folder, 'EllesmereUINameplates.lua'), encoding='utf-8').read()
    a = s.index('local defaults = {') + len('local defaults = ')
    depth = 0
    for i in range(a, len(s)):
        depth += {'{': 1, '}': -1}.get(s[i], 0)
        if depth == 0:
            break
    t = re.sub(r'--[^\n]*', '', s[a:i + 1])
    t = re.sub(r'\(EllesmereUI\.IS_FOREVER == true\) and (.+?) or ([^,\n]+)', r'\1' if forever else r'\2', t)
    return Lua(t).val()


SKIP_PREFIX = ('_', 'friendly', 'nameOnly', 'showFriendly', 'debuffColors', 'stacking', 'hitbox')
SKIP = {'nameplateSize', 'showNPCTitles', 'showNPCRaidMarker', 'showFriendlyPlayers', 'useForeverStyle'}
DYNAMIC = re.compile(r'^(textSlot[A-Za-z]+?)(ColorMode|ClassColor|NameColorOn|NameColor|LevelColorOn|LevelColor|LevelDiffOn)$')


def wanted(key, value, known):
    if not isinstance(key, str) or key.startswith(SKIP_PREFIX) or key in SKIP or key.endswith('Seeded'):
        return False
    if key == 'font' and isinstance(value, str) and not (value.startswith('Interface\\AddOns\\EllesmereUI') or value.startswith('__')):
        return False
    if key in known:
        return True
    m = DYNAMIC.match(key)
    return bool(m and m.group(1) in known) or bool(re.match(r'^(debuff|buff|cc)DurationTextColor$', key))


def same(a, b):
    if isinstance(a, dict) and isinstance(b, dict):
        return set(a) == set(b) and all(same(a[k], b[k]) for k in a)
    if isinstance(a, bool) or isinstance(b, bool):
        return a is b
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        return abs(a - b) < 1e-6
    return a == b


def lua(v):
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        r = round(v, 4)
        return '%d' % r if r == int(r) else repr(r)
    if isinstance(v, str):
        return '"' + v.replace('\\', '\\\\').replace('"', '\\"') + '"'
    if all(isinstance(k, str) for k in v):
        return '{ ' + ', '.join('%s = %s' % (k, lua(v[k])) for k in sorted(v)) + ' }'
    return '{ ' + ', '.join(lua(v[k]) for k in sorted(v)) + ' }'


# key in the gallery: (which client's SavedVariables, the profile's name[, frozen]). A frozen style keeps its block in
# PlatesData.lua as it is: it was taken from a profile that keeps changing (Halo), at the moment the player wanted kept.
STYLES = [
    ('zodshock', 'retail', 'Zodshock UX with Claude'),
    ('zodshock3', 'forever', 'Zodshock v3'),
    ('jaywi', 'forever', 'JaywiUI'),
    ('halo', 'forever', 'Halo', True),  # the Halo profile's nameplates as they were on 2026-12-12
    ('jaywimine', 'forever', 'Halo', True),  # JaywiUI as the player tweaked it on the Halo profile, 2026-12-13, at 90% size
    ('claudeux', 'forever', 'Claude UX V2'),  # the profile the looks were made from: Halo (original) is it with Halo's touches
]


def main(folder, retail, forever, out):
    code = ''.join(open(f, encoding='utf-8', errors='replace').read() for f in glob.glob(os.path.join(folder, '*.lua')))
    known = set(re.findall(r'[A-Za-z_][A-Za-z0-9_]*', code))
    base = {'forever': defaults(folder, True), 'retail': defaults(folder, False)}
    sv = {'retail': saved(retail)['EllesmereUIDB'], 'forever': saved(forever)['EllesmereUIDB']}
    lines = ['local _, ns = ...', '',
             '-- Made by tools/plates.py from the account\'s own EllesmereUI profiles: what each profile\'s nameplates have that',
             '-- differs from EllesmereUI\'s defaults on WoW Forever (Plates.lua puts the defaults back first). Do not edit by hand.',
             'ns.PLATE_DATA = {']
    old = open(out, encoding='utf-8').read() if os.path.exists(out) else ''
    for key, client, name, *frozen in STYLES:
        kept = re.search(r'(    -- "[^"\n]*" \([^)\n]*\)\n    %s = \{\n.*?\n    \},\n)' % key, old, re.S)
        if frozen and kept:
            lines.append(kept.group(1).rstrip('\n'))
            print(key, 'kept as it was')
            continue
        p = sv[client]['profiles'][name]['addons']['EllesmereUINameplates']
        # A profile is stored without what is at its own client's default: where retail's and Forever's defaults for the
        # texts differ, what retail had is written out (the rest of the differences are how Forever behaves, kept).
        for k, v in base[client].items():
            if k.startswith('textSlot') and k not in p and not same(v, base['forever'].get(k)):
                p[k] = v
        keep = {k: v for k, v in p.items() if wanted(k, v, known) and not (k in base['forever'] and same(v, base['forever'][k]))}
        lines.append('    -- "%s" (%s)' % (name, 'retail' if client == 'retail' else 'WoW Forever'))
        lines.append('    %s = {' % key)
        lines += ['        %s = %s,' % (k, lua(keep[k])) for k in sorted(keep)]
        lines.append('    },')
        print(key, len(p), '->', len(keep))
    lines.append('}')
    open(out, 'w').write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    here = os.path.dirname(os.path.abspath(__file__))
    main(sys.argv[1], sys.argv[2], sys.argv[3], os.path.join(here, '..', 'PlatesData.lua'))
