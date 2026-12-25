"""Draws every Dawnsong bird as SVG from a small description of its markings.

Birds share one silhouette and one light source so they read as a set. Run render.js to turn
the SVGs into the app's image assets.
"""
import json, os, sys

BODY = "M58 150 C32 130 36 96 60 80 C73 71 77 62 81 52 C89 29 119 21 140 34 C160 47 164 73 154 92 C162 122 142 157 104 163 C86 166 69 160 58 150 Z"
OUT = "#FFF9EC"

def shade(hexcol, k):
    h = hexcol.lstrip('#'); c = [int(h[i:i+2], 16) for i in (0, 2, 4)]
    c = [round(v * k) if k <= 1 else round(v + (255 - v) * (k - 1)) for v in c]
    return '#%02X%02X%02X' % tuple(max(0, min(255, v)) for v in c)

TAILS = {
    'normal': "M66 128 C46 134 24 150 10 172 C22 178 34 176 42 170 C56 160 72 150 82 146 Z",
    'long':   "M66 124 C42 134 16 156 0 188 C12 194 24 190 32 182 C50 164 70 154 84 146 Z",
    'short':  "M64 132 C52 136 38 144 28 156 C36 164 46 164 54 160 C64 154 74 150 82 148 Z",
    'cocked': "M58 122 C44 108 34 86 34 60 C46 56 56 60 62 68 C68 88 76 104 88 116 Z",
    'forked': "M66 126 C42 134 14 154 -4 186 C14 178 26 172 34 166 C28 176 24 184 22 194 C42 178 66 158 84 146 Z",
}
CRESTS = {
    'point': "M84 50 C80 30 78 12 66 0 C90 2 114 10 130 30 Z",
    'small': "M86 44 C82 32 78 22 70 14 C88 14 108 18 122 28 Z",
    'shaggy': "M80 60 C66 50 60 42 52 36 L70 36 C64 26 62 18 58 10 L82 20 C82 12 84 6 84 0 C100 6 122 14 134 32 Z",
    'plume': "M118 28 C116 10 124 -4 140 -6 C148 -4 146 8 138 8 C130 10 128 20 130 30 Z",
}
WING = "M116 100 C122 122 104 146 74 150 C56 152 40 150 24 156 C34 138 44 116 62 102 C80 90 108 86 116 100 Z"

def beak(kind, col, pose):
    dark = shade(col, .72)
    L = {'cone': 176, 'thin': 180, 'small': 170, 'long': 206, 'needle': 214, 'dagger': 204, 'curved': 190}[kind]
    h = {'cone': 13, 'thin': 6, 'small': 7, 'long': 9, 'needle': 3.5, 'dagger': 10, 'curved': 6}[kind]
    x, y = 152, 64
    if pose == 'sing':
        up, dn = -h * .9 - 9, h * .9 + 9
        L -= 4
        return (f'<path d="M{x} {y-h} Q{(x+L)/2} {y-h+up*.5} {L} {y+up} Q{(x+L)/2} {y-1} {x} {y+2} Z" fill="{col}"/>'
                f'<path d="M{x} {y-1} Q{(x+L)/2} {y+2} {L-6} {y+dn} Q{(x+L)/2} {y+h+dn*.4} {x} {y+h} Z" fill="{dark}"/>'
                f'<path d="M{x} {y-1} L{x+9} {y+1} L{x} {y+4} Z" fill="#B5473C"/>')
    if kind == 'curved':
        return f'<path d="M{x} {y-h} Q{L-10} {y-4} {L} {y+13} Q{L-18} {y+8} {x} {y+h} Z" fill="{col}"/>'
    return (f'<path d="M{x} {y-h} Q{(x+L)/2+4} {y-h*.7} {L} {y+3} L{x} {y+3} Z" fill="{col}"/>'
            f'<path d="M{x} {y+2} L{L} {y+3} Q{(x+L)/2} {y+h} {x} {y+h} Z" fill="{dark}"/>')

def bird(s, pose='idle'):
    back = s['back']; belly = s.get('belly', back); breast = s.get('breast', belly)
    head = s.get('head', back); wing = s.get('wing', shade(back, .82)); tail = s.get('tail', shade(back, .74))
    legs = s.get('legs', '#5B4A42'); uid = s['id'] + pose
    crest = CRESTS.get(s.get('crest'))
    tailp = TAILS[s.get('tailShape', 'normal')]
    g = []
    # markings, clipped to the body
    m = [f'<rect x="-10" y="-10" width="240" height="240" fill="{back}"/>',
         f'<path d="M150 84 C170 120 150 170 100 172 C76 172 62 162 56 152 C84 156 108 140 118 112 C122 100 130 88 150 84 Z" fill="{belly}"/>',
         f'<path d="M164 72 C178 108 160 146 118 152 C112 146 118 136 121 124 C124 108 116 98 124 86 C136 74 150 68 164 72 Z" fill="{breast}"/>',
         f'<path d="M74 74 C80 40 96 18 128 22 C166 26 172 66 156 90 C140 100 124 92 110 90 C96 88 82 84 74 74 Z" fill="{head}"/>']
    if 'cap' in s: m.append(f'<path d="M72 70 C80 34 100 16 128 20 C150 24 162 40 162 54 C140 46 110 50 92 66 C86 72 78 74 72 70 Z" fill="{s["cap"]}"/>')
    if 'nape' in s: m.append(f'<path d="M66 84 C76 58 82 40 96 30 C100 50 98 74 90 92 C82 98 70 94 66 84 Z" fill="{s["nape"]}"/>')
    if 'cheek' in s: m.append(f'<ellipse cx="122" cy="74" rx="24" ry="14" fill="{s["cheek"]}" transform="rotate(-8 122 74)"/>')
    if 'throat' in s: m.append(f'<path d="M166 66 C168 84 158 100 142 102 C130 98 126 86 130 76 C142 78 154 74 166 66 Z" fill="{s["throat"]}"/>')
    if 'bib' in s: m.append(f'<path d="M166 66 C170 96 156 112 140 110 C128 100 126 86 130 74 C142 78 156 74 166 66 Z" fill="{s["bib"]}"/>')
    if 'mask' in s:
        shp = {'eye': "M166 50 C150 44 128 46 104 62 C116 74 142 76 166 74 Z",
               'face': "M170 42 C150 38 138 48 134 62 C132 78 146 90 164 86 Z",
               'line': "M168 58 C146 54 120 54 92 68 C116 66 146 68 168 66 Z",
               'wide': "M168 46 C146 38 116 44 92 64 C104 84 142 86 168 78 Z"}[s.get('maskShape', 'eye')]
        m.append(f'<path d="{shp}" fill="{s["mask"]}"/>')
    if 'brow' in s: m.append(f'<path d="M160 48 C140 38 114 42 90 58 C112 50 138 50 160 54 Z" fill="{s["brow"]}"/>')
    if 'collar' in s: m.append(f'<path d="M84 86 C104 98 132 104 158 96" stroke="{s["collar"]}" stroke-width="8" fill="none" stroke-linecap="round"/>')
    if 'band' in s: m.append(f'<path d="M104 106 C122 120 146 120 164 104" stroke="{s["band"]}" stroke-width="12" fill="none"/>')
    if 'flank' in s: m.append(f'<ellipse cx="120" cy="140" rx="24" ry="13" fill="{s["flank"]}" transform="rotate(-24 120 140)"/>')
    if 'rump' in s: m.append(f'<ellipse cx="66" cy="146" rx="26" ry="16" fill="{s["rump"]}"/>')
    if 'spot' in s: m.append(f'<circle cx="138" cy="118" r="8" fill="{s["spot"]}"/>')
    if 'dots' in s:
        for x, y in [(128,104),(142,108),(120,118),(134,122),(148,122),(112,132),(126,136),(140,138),(104,146),(118,150),(132,150)]:
            m.append(f'<ellipse cx="{x}" cy="{y}" rx="3.4" ry="4.4" fill="{s["dots"]}"/>')
    if 'streaks' in s:
        for x, y in [(128,102),(140,106),(118,116),(132,120),(146,120),(112,132),(126,136),(138,136),(120,150)]:
            m.append(f'<path d="M{x} {y} l-3 10" stroke="{s["streaks"]}" stroke-width="3.6" stroke-linecap="round"/>')
    if 'redspot' in s: m.append(f'<path d="M72 64 C76 46 86 34 98 30 C102 42 96 58 84 68 Z" fill="{s["redspot"]}"/>')
    # soft light from the upper right, soft shade underneath
    m.append('<path d="M50 150 C80 176 140 170 160 110 L170 190 L40 190 Z" fill="#1D2B3A" opacity=".10"/>')
    m.append('<ellipse cx="132" cy="36" rx="26" ry="10" fill="#FFFFFF" opacity=".16" transform="rotate(14 132 36)"/>')

    w = [f'<path d="{WING}" fill="{wing}"/>',
         f'<path d="M104 116 C90 134 66 142 40 146" stroke="{shade(wing, .72)}" stroke-width="3.4" fill="none" stroke-linecap="round"/>',
         f'<path d="M106 104 C92 122 72 130 50 134" stroke="{shade(wing, .72)}" stroke-width="3.4" fill="none" stroke-linecap="round"/>']
    if 'bars' in s:
        w += [f'<path d="M110 118 C104 126 98 130 90 134" stroke="{s["bars"]}" stroke-width="6" stroke-linecap="round" fill="none"/>',
              f'<path d="M98 108 C92 116 84 120 76 124" stroke="{s["bars"]}" stroke-width="6" stroke-linecap="round" fill="none"/>']
    if 'shoulder' in s:
        w.append(f'<path d="M116 100 C118 112 112 122 102 124 C94 118 92 104 100 94 C108 92 114 94 116 100 Z" fill="{s["shoulder"]}"/>')
        if 'shoulderEdge' in s: w.append(f'<path d="M94 120 C102 128 110 124 116 114" stroke="{s["shoulderEdge"]}" stroke-width="5" fill="none" stroke-linecap="round"/>')
    if 'wingdots' in s:
        for x, y in [(98,108),(84,112),(92,122),(76,124),(82,134),(66,134),(62,144),(50,146)]:
            w.append(f'<circle cx="{x}" cy="{y}" r="3.2" fill="{s["wingdots"]}"/>')
    if 'barring' in s:
        for x, y in [(100,104),(88,108),(76,114),(66,124),(56,134)]:
            w.append(f'<path d="M{x} {y} l10 16" stroke="{s["barring"]}" stroke-width="4.2" stroke-linecap="round"/>')

    ex, ey = 134, 60
    if pose == 'sleep':
        eye = f'<path d="M{ex-8} {ey} q8 7 16 0" stroke="{s.get("lid", s.get("halo", "#241F2B"))}" stroke-width="3.6" fill="none" stroke-linecap="round"/>'
    else:
        ring = f'<circle cx="{ex}" cy="{ey}" r="10.6" fill="{s["ring"]}"/>' if 'ring' in s else (
            f'<circle cx="{ex}" cy="{ey}" r="9.6" fill="{s["halo"]}"/>' if 'halo' in s else '')
        eye = ring + f'<circle cx="{ex}" cy="{ey}" r="7.8" fill="{s.get("eye", "#241F2B")}"/>'
        if 'eye' in s: eye += f'<circle cx="{ex}" cy="{ey}" r="4.4" fill="#241F2B"/>'
        eye += f'<circle cx="{ex+2.8}" cy="{ey-2.8}" r="2.7" fill="#FFFFFF"/>'

    crestp = f'<path d="{crest}" fill="{s.get("crestCol", s.get("cap", head))}"/>' if crest else ''
    blush = f'<circle cx="120" cy="78" r="7" fill="#F28C7A" opacity="{s.get("blush", .28)}"/>'
    bk = beak(s.get('beak', 'cone'), s.get('beakCol', '#4A4048'), pose)
    legsp = ''.join(f'<path d="M{x} 158 l3 20 M{x+3} 178 l11 4 M{x+3} 178 l-9 4" stroke="{legs}" stroke-width="4.6" stroke-linecap="round" fill="none"/>' for x in (92, 114))

    parts = (f'<path d="{tailp}" fill="{tail}"/>'
             + (f'<path d="{tailp}" fill="none" stroke="{s["tailBar"]}" stroke-width="3" opacity=".9" clip-path="url(#t{uid})"/>' if 'tailBar' in s else '')
             + legsp + crestp + f'<g clip-path="url(#b{uid})">{"".join(m)}</g>' + bk + blush + eye + ''.join(w))
    outline = (f'<g fill="{OUT}" stroke="{OUT}" stroke-width="13" stroke-linejoin="round" stroke-linecap="round">'
               f'<path d="{tailp}"/><path d="{BODY}"/><path d="{WING}"/>' + (f'<path d="{crest}"/>' if crest else '')
               + ''.join(f'<path d="M{x} 158 l3 20 M{x+3} 178 l11 4 M{x+3} 178 l-9 4" fill="none"/>' for x in (92, 114))
               + bk.replace('fill="', 'data-f="') + '</g>')
    tilt = 'rotate(-9 104 170)' if pose == 'sing' else ''
    k = s.get('scale', 1)
    # viewBox leaves room for long bills, tails and crests
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-30 -34 256 256" width="256" height="256">'
            f'<defs><clipPath id="b{uid}"><path d="{BODY}"/></clipPath><clipPath id="t{uid}"><path d="{tailp}"/></clipPath></defs>'
            f'<g transform="translate({104*(1-k):.2f} {182*(1-k):.2f}) scale({k}) {tilt}">{outline}{parts}</g></svg>')

W, K = '#FBF6EA', '#2B2A33'
BIRDS = [
    # Backyard
    dict(id='robin', blush=.0, back='#6B6660', head='#3F3D42', breast='#D9652F', belly='#DD7038', beak='thin', beakCol='#E8B13C', ring=W, wing='#5C5752'),
    dict(id='chickadee', halo='#8E929A', back='#9AA0A3', head=W, cap=K, bib=K, breast=W, belly='#F3E4CB', wing='#7E868C', beak='small', beakCol=K, bars='#E9ECEA', scale=.92),
    dict(id='cardinal', halo='#8A8291', blush=.0, back='#CF2E2E', head='#D83434', belly='#DB4038', wing='#A92429', tail='#9E2027', crest='point', mask=K, maskShape='face', beak='cone', beakCol='#F0803C', tailShape='long'),
    # Orchard
    dict(id='goldfinch', blush=.4, back='#F4C92E', belly='#F9DA5A', cap=K, wing=K, bars=W, tail=K, beak='cone', beakCol='#F0A04B', scale=.92),
    dict(id='waxwing', halo='#8E8C94', back='#B08A62', head='#C09A70', belly='#EBD98C', breast='#C6A078', crest='small', mask=K, maskShape='line', wing='#7F858C', tail='#6D737B', tailBar='#F2C230', beak='small', beakCol=K, shoulder='#8D8F92'),
    dict(id='oriole', halo='#77747F', blush=.0, back=K, head=K, breast='#F2862A', belly='#F5963B', wing=K, bars=W, tail='#E07C28', beak='thin', beakCol='#8B95A5'),
    # Woodland
    dict(id='bluejay', back='#4E86CF', head='#5B93DB', breast='#E6E9EE', belly='#F2F2EE', cheek='#EEF1F4', crest='point', collar=K, wing='#3F74BD', barring='#22344F', bars=W, tail='#3F74BD', beak='thin', beakCol=K, tailShape='long'),
    dict(id='downy', halo='#FBF6EA', back=K, head=W, cap=K, redspot='#D8322F', mask=K, maskShape='line', breast=W, belly=W, wing=K, wingdots=W, tail=K, beak='thin', beakCol='#5A5660', tailShape='short'),
    dict(id='nuthatch', halo='#8E929A', back='#7F9BB3', head=W, cap=K, breast=W, belly='#F4EDE0', flank='#C98058', wing='#6D889F', tail='#55697B', beak='thin', beakCol='#4A505A', tailShape='short'),
    # Marsh
    dict(id='redwing', halo='#77747F', back='#2C2B36', belly='#31303C', wing='#232230', shoulder='#DD3B2D', shoulderEdge='#F3C646', tail='#201F2B', beak='thin', beakCol='#3A3844', blush=.0),
    dict(id='kingfisher', back='#5D8FB3', head='#5486AB', breast=W, belly=W, throat=W, collar=W, band='#5486AB', flank='#C06A45', crest='shaggy', wing='#4D7DA1', wingdots=W, tail='#436E8F', beak='dagger', beakCol='#3B3B47', tailShape='short'),
    dict(id='yellowthroat', halo='#8E8C94', blush=.0, back='#9A9A4E', head='#A5A254', throat='#F7D33B', breast='#F7D33B', belly='#F3E39A', mask=K, maskShape='wide', brow='#E4E3DA', wing='#84853F', beak='thin', beakCol=K, tailShape='cocked', scale=.92),
    # Meadow
    dict(id='bluebird', back='#3F7FD0', head='#4A8ADB', breast='#D77A45', throat='#D77A45', belly=W, wing='#3269B4', tail='#2F62A8', beak='thin', beakCol=K),
    dict(id='swallow', halo='#7F9BDB', blush=.0, back='#2F4F93', head='#36589F', throat='#C2562F', breast='#EDC08F', belly='#F3D3A8', cap='#2F4F93', wing='#263F78', tail='#22386B', tailShape='forked', beak='small', beakCol=K),
    dict(id='indigo', halo='#8FA2EE', blush=.0, back='#3957C9', head='#3246AE', belly='#4A72DC', wing='#2B3F92', tail='#28397F', beak='cone', beakCol='#9AA3B4', scale=.94),
    # Pine Ridge
    dict(id='junco', halo='#8B92A0', blush=.0, back='#5B6270', head='#4C525F', breast='#5B6270', belly=W, wing='#4A505C', tail='#3E434E', beak='cone', beakCol='#F1B9A6'),
    dict(id='titmouse', back='#8D9AA8', head='#97A4B2', breast='#EDEBE6', belly=W, throat='#EDEBE6', flank='#E0A070', crest='point', crestCol='#8593A2', wing='#77848F', beak='small', beakCol=K, scale=.96),
    dict(id='tanager', blush=.0, back='#E0302A', belly='#E63C30', wing=K, tail=K, beak='cone', beakCol='#D9C7A0'),
    # Desert
    dict(id='vermilion', halo='#B9A9AD', blush=.0, back='#4B3F42', head='#E8352B', cap='#EE4030', mask='#4B3F42', maskShape='line', breast='#EC4030', belly='#EE5140', wing='#463A3E', tail='#3C3236', crest='small', beak='small', beakCol=K, scale=.94),
    dict(id='cactuswren', back='#9A6E4B', head='#8E6342', cap='#7A5236', brow=W, breast=W, belly='#F0DCBE', dots='#4B3528', wing='#8A5F40', barring='#E9D8BC', tail='#7A5236', tailBar=W, beak='curved', beakCol='#5B4A42', tailShape='cocked'),
    dict(id='verdin', back='#A3A09B', head='#F0CE3E', cap='#F0CE3E', breast='#C9C6C0', belly='#DAD7D0', wing='#8E8A85', shoulder='#A9502F', beak='small', beakCol=K, scale=.88),
    # High Canopy
    dict(id='painted', blush=.0, back='#8FC33E', head='#3F55C0', breast='#E3382E', belly='#E8452F', throat='#E3382E', ring='#E3382E', wing='#5E8F3C', tail='#7B3B45', beak='cone', beakCol='#8E8C94', scale=.94),
    dict(id='hummingbird', back='#3FA46B', head='#44AC72', throat='#D7264C', breast='#EFEDE6', belly='#D9DDD2', wing='#5C6470', tail='#2E5F4A', tailShape='short', beak='needle', beakCol=K, scale=.82),
    dict(id='woodthrush', back='#A8683C', head='#B9713F', cap='#C1743E', breast=W, belly=W, dots='#4A3427', wing='#98592F', ring=W, tail='#94603C', beak='thin', beakCol='#6B5648'),
    # Rare visitors
    dict(id='eurorobin', back='#8C7A5C', head='#E77A35', cap='#8C7A5C', breast='#E77A35', throat='#E77A35', belly='#F3EDE0', wing='#7A6A4F', beak='small', beakCol=K, scale=.94),
    dict(id='bluetit', halo='#8FA6D8', back='#7FA85A', head=W, cap='#3F86D6', mask='#28406E', maskShape='line', bib='#28406E', breast='#F6D643', belly='#F8DF66', wing='#4381C9', bars=W, tail='#3B73B6', beak='small', beakCol=K, scale=.9),
    dict(id='bullfinch', halo='#77747F', blush=.0, back='#8D97A4', head='#E8705E', cap=K, mask=K, maskShape='face', breast='#E8705E', belly='#EC7E6B', wing='#33323D', bars='#E9ECEA', tail=K, beak='cone', beakCol=K),
]

if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for b in BIRDS:
        for pose in ('idle', 'sing', 'sleep'):
            open(f'{out}/{b["id"]}-{pose}.svg', 'w').write(bird(b, pose))
    json.dump([b['id'] for b in BIRDS], open(f'{out}/ids.json', 'w'))
    print(len(BIRDS), 'birds')
