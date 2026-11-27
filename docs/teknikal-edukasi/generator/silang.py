"""Crosshair (garis silang) untuk artboard 7e: garis vertikal di bar yang ditunjuk kursor,
menembus panel harga, volume, dan indikator, plus titik di harga tutup dan di garis indikator,
dan satu baris angka di kepala kartu. DATA CONTOH dari contoh_*.json (sama dengan yang dipakai app)."""
import json, re

def _f(v, d=2):
    if v is None: return "-"
    s = f"{abs(v):,.{d}f}".replace(",", "X").replace(".", ",").replace("X", ".")
    return ("−" if v < 0 else "") + s

def _geom_chart(k, W=428, HP=170):
    b = k["bar"]; n = len(b)
    lo = min(x[2] for x in b); hi = max(x[1] for x in b); pad = (hi - lo) * 0.10; lo -= pad; hi += pad * 1.4
    y = lambda p: (hi - p) / (hi - lo) * HP
    yc = [round(y(x[3]), 1) for x in b]
    info = [f"Hari {i+1}  B {_f(x[0])}  T {_f(x[1])}  R {_f(x[2])}  P {_f(x[3])}" for i, x in enumerate(b)]
    return dict(w=W, n=n, h=HP + 36, yc=yc, yi=[None] * n, info=info)

def _geom_stoch(k, W=664, HP=170, HV=30, HS=78):
    b = k["bar"]; n = len(b)
    lo = min(x[2] for x in b); hi = max(x[1] for x in b); pad = (hi - lo) * 0.06; lo -= pad; hi += pad
    y = lambda p: (hi - p) / (hi - lo) * HP
    st = HP + 4 + HV + 10; ys = lambda v: st + (100 - v) / 100 * HS
    K, D = k["acuan"]["k"], k["acuan"]["d"]
    info = [f"Hari {i+1}  P {_f(x[3])}  %K {_f(K[i],1)}  %D {_f(D[i],1)}" for i, x in enumerate(b)]
    return dict(w=W, n=n, h=st + HS, yc=[round(y(x[3]), 1) for x in b],
                yi=[None if v is None else round(ys(v), 1) for v in K], info=info)

def _geom_macd(k, W=428, HP=160, HM=100):
    b = k["bar"]; n = len(b)
    lo = min(x[2] for x in b); hi = max(x[1] for x in b); pad = (hi - lo) * 0.03; lo -= pad; hi += pad
    y = lambda p: (hi - p) / (hi - lo) * HP
    M, S, H = k["acuan"]["garis"], k["acuan"]["sinyal"], k["acuan"]["histogram"]
    hanya = k["panel"] == "histogram"
    vals = [v for v in (H if hanya else M + S + H) if v is not None]
    mx = max(abs(min(vals)), abs(max(vals))) * 1.1
    st = HP + 10; ym = lambda v: st + (mx - v) / (2 * mx) * HM
    seri = H if hanya else M
    info = [f"Hari {i+1}  P {_f(x[3])}  MACD {_f(M[i])}  Sinyal {_f(S[i])}  Hist {_f(H[i])}" for i, x in enumerate(b)]
    return dict(w=W, n=n, h=st + HM, yc=[round(y(x[3]), 1) for x in b],
                yi=[None if v is None else round(ym(v), 1) for v in seri], info=info)

def pasang(body, kartu, geom, mulai):
    """Tambahkan crosshair ke tiap kartu di body (urutan sama dengan kartu JSON). Kembalikan body baru dan data."""
    cards = body.split('<div class="card">')
    assert len(cards) - 1 == len(kartu), (len(cards) - 1, len(kartu))
    out = [cards[0]]; data = {}
    for j, (c, k) in enumerate(zip(cards[1:], kartu)):
        key = f"k{mulai + j}"; g = geom(k); data[key] = g
        assert k["judul"] in c[:400], (k["judul"], c[:200])
        c = c.replace('</span></div>',
                      f'</span><span class="mono" style="margin-left:auto;font-size:10.5px;color:#C5D3E3;white-space:nowrap">{{{{ch.{key}.info}}}}</span></div>', 1)
        c = re.sub(r'<svg (width="\d+" height="\d+" viewBox="[^"]*") style="([^"]*)" aria-hidden="true">',
                   lambda m: f'<svg {m.group(1)} style="{m.group(2)};cursor:crosshair" aria-hidden="true" onMouseMove="{{{{ch.{key}.move}}}}" onMouseLeave="{{{{ch.{key}.leave}}}}">', c, count=1)
        lapis = (f'<line x1="{{{{ch.{key}.x}}}}" x2="{{{{ch.{key}.x}}}}" y1="0" y2="{g["h"]}" stroke="#C5D3E3" stroke-width="1" stroke-dasharray="3 2" opacity="{{{{ch.{key}.op}}}}"/>'
                 f'<circle cx="{{{{ch.{key}.x}}}}" cy="{{{{ch.{key}.yc}}}}" r="3.2" fill="none" stroke="#FFFFFF" stroke-width="1.3" opacity="{{{{ch.{key}.op}}}}"/>'
                 f'<circle cx="{{{{ch.{key}.x}}}}" cy="{{{{ch.{key}.yi}}}}" r="3.2" fill="none" stroke="#FFFFFF" stroke-width="1.3" opacity="{{{{ch.{key}.opi}}}}"/>')
        i = c.index('</svg>'); c = c[:i] + lapis + c[i:]
        out.append(c)
    return '<div class="card">'.join(out), data

def js(data):
    """Potongan JS untuk renderVals: membangun objek ch dari state {hc, hi}."""
    d = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    return d
