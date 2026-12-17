"""Artboard Pola chart v2: 17 bentuk dari slide + teks Ikhsan. DATA CONTOH acak-tetap."""
import random
OUT = "Pola.dc.html"
N = 100

def interp(points, n):
    out = []
    for i in range(n):
        for (i0, p0), (i1, p1) in zip(points, points[1:]):
            if i0 <= i <= i1:
                out.append(p0 + (p1 - p0) * (i - i0) / (i1 - i0)); break
    return out

def build(points, seed, spikes=(), noise=0.5, gaps=(), vp=None, vup=1.0):
    rnd = random.Random(seed)
    base = interp(points, N)
    c = [v + rnd.gauss(0, noise) for v in base]
    o = [c[0]] + c[:-1]
    for g in gaps:
        o[g] = c[g] - 1.2
    h = [max(a, b) + abs(rnd.gauss(0, noise * .6)) for a, b in zip(o, c)]
    l = [min(a, b) - abs(rnd.gauss(0, noise * .6)) for a, b in zip(o, c)]
    prof = interp(vp, N) if vp else [1.0] * N
    v = []
    for i in range(N):
        m = rnd.uniform(.75, 1.25) * prof[i] * (3 if i in spikes else 1)
        if vup > 1 and c[i] >= o[i]: m *= vup
        if vup < 1 and c[i] < o[i]: m *= 1 / vup
        v.append(m)
    return dict(o=o, h=h, l=l, c=c, v=v)

def svg(d, w, hp, hv, marks, hlines, slines):
    lo = min(d["l"]) - 1; hi = max(d["h"]) + 4
    slot = (w - 8) / N; bw = max(1.4, slot * .6)
    xs = [4 + (i + .5) * slot for i in range(N)]
    y = lambda p: (hi - p) / (hi - lo) * hp
    P = []
    for p, t in hlines:
        P.append(f'<line x1="0" x2="{w}" y1="{y(p):.1f}" y2="{y(p):.1f}" stroke="#E8B04B" stroke-dasharray="4 3"/>')
        P.append(f'<text x="{w-2}" y="{y(p)-2:.1f}" text-anchor="end" class="ax">{t}</text>')
    for i0, p0, i1, p1 in slines:
        P.append(f'<line x1="{xs[i0]:.1f}" x2="{xs[i1]:.1f}" y1="{y(p0):.1f}" y2="{y(p1):.1f}" stroke="#E8B04B" stroke-dasharray="4 3"/>')
    for i in range(N):
        col = "#3DDC97" if d["c"][i] >= d["o"][i] else "#FF6B6B"
        x = xs[i]
        P.append(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{y(d["h"][i]):.1f}" y2="{y(d["l"][i]):.1f}" stroke="{col}"/>')
        yt, yb = y(max(d["o"][i], d["c"][i])), y(min(d["o"][i], d["c"][i]))
        P.append(f'<rect x="{x-bw/2:.1f}" y="{yt:.1f}" width="{bw:.1f}" height="{max(1,yb-yt):.1f}" fill="{col}"/>')
    vm = max(d["v"]); vt = hp + 6
    for i in range(N):
        hh = d["v"][i] / vm * (hv - 6)
        col = "#3DDC97" if d["c"][i] >= d["o"][i] else "#FF6B6B"
        P.append(f'<rect x="{xs[i]-bw/2:.1f}" y="{vt+hv-6-hh:.1f}" width="{bw:.1f}" height="{hh:.1f}" fill="{col}" opacity=".45"/>')
    for i, t in marks:
        P.append(f'<text x="{xs[i]:.1f}" y="{y(d["h"][i])-5:.1f}" text-anchor="middle" class="mk">{t}</text>')
    for i, t in [m for m in marks if False]:
        pass
    return "".join(P)

def S(j, w, pts, teks, marks=(), hl=(), sl=(), spikes=(), gaps=()):
    return dict(j=j, w=w, pts=pts, teks=teks, marks=list(marks), hl=list(hl), sl=list(sl), spikes=spikes, gaps=gaps)

G, R, B, Y = "#3DDC97", "#FF6B6B", "#5AAEFF", "#E8B04B"
GRUP = [
 ("Tren dan kejadian", [
  S("UPTREND", G, [(0,100),(20,110),(30,104),(50,122),(60,116),(80,135),(99,146)],
    "Puncak dan dasar terus naik (higher high, higher low). Turun sebentar ke dasar yang lebih tinggi adalah bagian biasa dari tren ini.",
    marks=[(20,"HH"),(50,"HH"),(80,"HH")]),
  S("DOWNTREND", R, [(0,146),(20,135),(30,141),(50,122),(60,128),(80,110),(99,100)],
    "Puncak dan dasar terus turun (lower high, lower low). Naik sebentar ke puncak yang lebih rendah adalah bagian biasa dari tren ini.",
    marks=[(30,"LH"),(60,"LH")]),
  S("BASE / KONSOLIDASI", Y, [(0,100),(30,102),(55,98),(80,101),(99,100)],
    "Harga bergerak menyamping dalam rentang. Rentangnya sering makin sempit dan volume mereda.",
    hl=[(103,"atas"),(97,"bawah")]),
  S("BREAKOUT", G, [(0,100),(35,101),(60,99),(72,100),(78,109),(99,112)],
    "Penutupan di atas resistance, idealnya dengan volume naik. Yang diamati: apakah harga bertahan di atas level itu.",
    marks=[(78,"tembus")], hl=[(103,"resistance")], spikes=(76,77,78)),
  S("PULLBACK", G, [(0,100),(15,110),(25,104),(35,110.5),(45,105),(55,118),(65,111.5),(80,120),(99,128)],
    "Setelah menembus level, harga kembali menguji level itu. Level yang ditembus bisa berganti peran, misalnya resistance menjadi support.",
    marks=[(65,"uji")], hl=[(111,"resistance lama")]),
  S("GAP", B, [(0,100),(50,106),(51,115),(99,119)],
    "Harga dibuka jauh di luar rentang hari sebelumnya sehingga ada celah kosong di chart. Pada data akhir hari, celah besar juga bisa muncul karena aksi korporasi, bukan karena pasar.",
    marks=[(51,"gap")], gaps=(51,), spikes=(51,)),
 ]),
 ("Pola pembalikan", [
  S("HEAD & SHOULDERS", R, [(0,100),(15,108),(30,115),(40,108),(50,125),(60,108),(70,116),(80,105),(99,96)],
    "Tiga puncak setelah tren naik, puncak tengah (kepala) paling tinggi. Neckline menghubungkan dua lembah. Pola dianggap selesai saat neckline ditembus ke bawah.",
    marks=[(30,"bahu"),(50,"kepala"),(70,"bahu")], hl=[(107,"neckline")]),
  S("INVERTED HEAD & SHOULDERS", G, [(0,125),(15,117),(30,110),(40,117),(50,100),(60,117),(70,109),(80,120),(99,129)],
    "Cermin dari Head and Shoulders: tiga lembah setelah tren turun, lembah tengah paling dalam. Selesai saat neckline ditembus ke atas.",
    hl=[(118,"neckline")], spikes=(80,81)),
  S("TRIPLE TOP", R, [(0,100),(15,120),(25,112),(40,121),(52,112),(66,120),(78,109),(99,101)],
    "Tiga puncak di area harga yang berdekatan, tertahan resistance yang sama. Puncaknya tidak harus persis sama. Dikonfirmasi bila support di bawahnya ditembus.",
    marks=[(15,"1"),(40,"2"),(66,"3")], hl=[(122,"resistance"),(111,"support")]),
  S("TRIPLE BOTTOM", G, [(0,125),(15,105),(25,113),(40,104),(52,113),(66,105),(78,116),(99,124)],
    "Tiga lembah di area berdekatan setelah tren turun. Dikonfirmasi bila resistance di atasnya ditembus.",
    hl=[(114,"resistance"),(103,"support")]),
  S("DOUBLE TOP", R, [(0,100),(25,120),(45,108),(62,121),(78,106),(99,98)],
    "Dua puncak di area berdekatan setelah tren naik. Dikonfirmasi bila lembah di antara keduanya (neckline) ditembus ke bawah.",
    marks=[(25,"1"),(62,"2")], hl=[(108,"neckline")]),
  S("DOUBLE BOTTOM", G, [(0,120),(25,100),(45,112),(62,99),(78,113),(99,118)],
    "Dua lembah di area berdekatan setelah tren turun. Dikonfirmasi bila puncak di antara keduanya (neckline) ditembus ke atas.",
    hl=[(112,"neckline")], spikes=(77,78)),
  S("RISING WEDGE", R, [(0,100),(12,110),(22,106),(34,115),(44,112),(56,119),(64,117),(72,121),(80,115),(99,105)],
    "Dua garis yang sama-sama naik tetapi makin menyempit. Sering dibahas sebagai pembalikan turun, tetapi bisa juga muncul di tengah tren.",
    sl=[(12,110,72,121),(22,106,64,117)]),
  S("FALLING WEDGE", G, [(0,122),(12,112),(22,116),(34,107),(44,110),(56,103),(64,105),(72,101),(80,108),(99,118)],
    "Dua garis yang sama-sama turun tetapi makin menyempit. Cermin dari rising wedge.",
    sl=[(22,116,64,105),(12,112,72,101)]),
  S("ROUNDING BOTTOM", G, [(0,120),(15,111),(30,105),(45,102),(55,102),(70,106),(85,113),(99,121)],
    "Penurunan yang melambat lalu berbalik naik dengan bentuk membulat, tanpa pegangan seperti cup and handle. Biasanya terbentuk dalam waktu lama.",
    marks=[(50,"dasar")]),
 ]),
 ("Pola kelanjutan", [
  S("SYMMETRICAL TRIANGLE", B, [(0,92),(12,118),(24,104),(36,115),(48,107),(60,112),(70,109),(78,111),(90,119),(99,122)],
    "Puncak makin rendah dan lembah makin tinggi sampai dua garis bertemu. Sering dibahas sebagai pola kelanjutan, tetapi arah keluarnya bisa ke dua sisi.",
    sl=[(12,118,78,111),(24,104,70,109)]),
  S("ASCENDING TRIANGLE", G, [(0,96),(12,115),(24,104),(36,115),(48,108),(60,115),(70,111),(78,115),(90,122),(99,124)],
    "Resistance datar dengan lembah yang makin tinggi. Arah keluar baru diketahui setelah salah satu garis ditembus.",
    sl=[(12,115,78,115),(24,104,70,111)], spikes=(84,85)),
  S("DESCENDING TRIANGLE", R, [(0,122),(12,105),(24,117),(36,105),(48,113),(60,105),(70,110),(78,105),(90,98),(99,95)],
    "Support datar dengan puncak yang makin rendah. Arah keluar baru diketahui setelah salah satu garis ditembus.",
    sl=[(12,105,78,105),(24,117,70,110)]),
  S("FLAG", G, [(0,100),(20,125),(28,121),(34,124),(42,119),(48,122),(56,117),(62,120),(75,132),(99,138)],
    "Gerakan tajam (tiang) lalu saluran sempit yang sedikit melawan arah (bendera). Ada versi naik dan versi turun.",
    marks=[(10,"tiang")], sl=[(20,125,62,120),(28,121,56,117)]),
  S("PENNANT", G, [(0,100),(20,125),(26,119),(32,124),(38,120),(44,123),(50,121),(56,122.5),(60,122),(75,133),(99,138)],
    "Mirip flag, tetapi bagian setelah tiang berbentuk segitiga kecil yang menyempit. Ada versi naik dan versi turun.",
    marks=[(10,"tiang")], sl=[(20,125,56,122.5),(26,119,50,121)]),
  S("RECTANGLE", B, [(0,95),(15,110),(25,118),(35,110),(45,118),(55,110),(65,118),(72,111),(80,124),(99,130)],
    "Harga tertahan di antara support dan resistance yang datar. Disebut juga box atau sideways. Dikonfirmasi saat salah satu batas ditembus.",
    hl=[(118.5,"resistance"),(109.5,"support")], spikes=(79,80)),
  S("CUP AND HANDLE", G, [(0,121),(10,118),(30,103),(45,100),(60,104),(75,118),(82,113),(88,115),(92,121),(99,126)],
    "Lembah membulat (cangkir) lalu turun sedikit (pegangan) sebelum kembali ke bibir cangkir. Biasanya didahului tren naik dan jarang ditemui.",
    marks=[(45,"cangkir"),(84,"pegangan")], hl=[(119.5,"bibir")]),
 ]),
]

W, HP, HV = 248, 92, 26
EXTRA = {
 "UPTREND": dict(vup=1.5, vol="Volume sering lebih besar di hari naik daripada di hari turun."),
 "DOWNTREND": dict(vup=0.66, vol="Volume sering lebih besar di hari turun daripada di hari naik."),
 "BASE / KONSOLIDASI": dict(vp=[(0,1.3),(99,0.55)], vol="Volume cenderung mengecil selama harga menyamping."),
 "BREAKOUT": dict(vp=[(0,1),(72,0.7),(99,1)], vol="Volume di hari tembus lebih besar dari biasanya."),
 "PULLBACK": dict(vp=[(0,1),(55,1.4),(65,0.6),(80,1.2),(99,1)], vol="Volume saat harga turun menguji level biasanya lebih kecil."),
 "GAP": dict(vol="Volume di hari gap sering jauh di atas rata-rata."),
 "HEAD & SHOULDERS": dict(vp=[(0,1),(30,1.5),(50,1.1),(70,0.7),(82,1.4),(99,1.1)], vol="Volume sering mengecil dari bahu kiri ke bahu kanan, lalu naik saat neckline ditembus."),
 "INVERTED HEAD & SHOULDERS": dict(vp=[(0,1),(30,1.2),(50,1),(70,0.7),(99,1.1)], vol="Volume sering naik saat neckline ditembus ke atas."),
 "TRIPLE TOP": dict(spikes=(77,78), vol="Volume di hari support ditembus menjadi pembanding."),
 "TRIPLE BOTTOM": dict(spikes=(74,75), vol="Volume di hari resistance ditembus menjadi pembanding."),
 "DOUBLE TOP": dict(spikes=(72,73), vol="Volume di hari neckline ditembus menjadi pembanding."),
 "DOUBLE BOTTOM": dict(vol="Volume di hari neckline ditembus ke atas menjadi pembanding."),
 "RISING WEDGE": dict(vp=[(0,1.4),(72,0.6),(99,1.1)], vol="Volume sering menurun selama wedge terbentuk."),
 "FALLING WEDGE": dict(vp=[(0,1.4),(72,0.6),(99,1.2)], vol="Volume sering menurun selama wedge terbentuk."),
 "ROUNDING BOTTOM": dict(vp=[(0,1.3),(50,0.5),(99,1.4)], vol="Volume sering ikut melengkung: kecil di dasar, naik di sisi kanan."),
 "SYMMETRICAL TRIANGLE": dict(vp=[(0,1.4),(78,0.6),(99,1)], spikes=(86,87), vol="Volume sering mengecil saat segitiga menyempit, lalu naik saat garis ditembus."),
 "ASCENDING TRIANGLE": dict(vp=[(0,1.3),(78,0.6),(99,1)], vol="Volume sering mengecil saat segitiga menyempit, lalu naik saat garis ditembus."),
 "DESCENDING TRIANGLE": dict(vp=[(0,1.3),(78,0.6),(99,1)], spikes=(83,84), vol="Volume sering mengecil saat segitiga menyempit, lalu naik saat garis ditembus."),
 "FLAG": dict(vp=[(0,1.6),(20,1.6),(23,0.55),(62,0.55),(66,1.5),(99,1)], vol="Volume besar di tiang, kecil selama bendera."),
 "PENNANT": dict(vp=[(0,1.6),(20,1.6),(23,0.55),(60,0.55),(64,1.5),(99,1)], vol="Volume besar di tiang, kecil selama panji."),
 "RECTANGLE": dict(vol="Volume di hari batas ditembus menjadi pembanding."),
 "CUP AND HANDLE": dict(vp=[(0,1.1),(45,0.5),(75,1.2),(84,0.7),(92,1.5),(99,1.3)], vol="Volume kecil di dasar cangkir, naik saat harga kembali ke bibir."),
}
seed = 1
sec_html = []
for nama, items in GRUP:
    cards = []
    for s in items:
        ex = EXTRA[s["j"]]
        d = build(s["pts"], seed, tuple(s["spikes"]) + tuple(ex.get("spikes", ())), gaps=s["gaps"], vp=ex.get("vp"), vup=ex.get("vup", 1.0)); seed += 1
        cards.append(f'''<div class="card"><div class="top"><span class="bar" style="background:{s["w"]}"></span><span class="jd" style="color:{s["w"]}">{s["j"]}</span></div>
<svg width="{W}" height="{HP+HV}" viewBox="0 0 {W} {HP+HV}" style="display:block;margin-top:5px" aria-hidden="true">{svg(d,W,HP,HV,s["marks"],s["hl"],s["sl"])}</svg>
<div class="teks">{s["teks"]}</div><div class="vol"><b>Volume.</b> {ex["vol"]}</div></div>''')
    sec_html.append(f'<div class="sec">{nama} · {len(items)}</div><div class="grid">{"".join(cards)}</div>')

CSS = """*{box-sizing:border-box}
.root{width:1440px;background:#0B1119;color:#E6EDF5;font-family:'IBM Plex Sans',sans-serif;padding:18px 24px 22px}
.ax{font-family:'IBM Plex Mono',monospace;font-size:8.5px;fill:#E8B04B}
.mk{font-family:'IBM Plex Mono',monospace;font-size:9px;fill:#E6EDF5}
.lbl{font-size:10px;letter-spacing:.08em;text-transform:uppercase;color:#8aa0b8}
.sec{font-size:12px;font-weight:600;letter-spacing:.06em;text-transform:uppercase;color:#8aa0b8;margin:16px 0 8px}
.grid{display:grid;grid-template-columns:repeat(5,1fr);gap:8px}
.card{background:#111a26;border:1px solid #1f2d3f;border-radius:6px;padding:8px 9px}
.top{display:flex;align-items:center;gap:7px}
.bar{width:3px;height:14px;border-radius:2px}
.jd{font-size:11px;font-weight:600;letter-spacing:.02em}
.teks{font-size:10.5px;line-height:1.4;color:#c5d3e3;margin-top:4px}
.vol{font-size:10px;line-height:1.38;color:#9fb3c8;margin-top:4px;border-top:1px dashed #243245;padding-top:4px}
.vol b{color:#c5d3e3;font-weight:600}
.bukti{margin-top:16px;background:#0f1722;border:1px solid #2a3a50;border-radius:6px;padding:12px 14px;font-size:11px;line-height:1.5;color:#c5d3e3}
.bukti b{color:#E6EDF5}
"""
html = f"""<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<title>Pola chart · edukasi</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans:wght@400;500;600&family=IBM+Plex+Mono:wght@400;500&display=swap" rel="stylesheet">
<style>
body{{margin:0}}
{CSS}
</style>
</helmet>
<div class="root">
<div class="lbl">Tab Teknikal · bentuk chart</div>
<div style="font-size:20px;font-weight:600;margin-top:3px">22 bentuk chart untuk dipelajari</div>
<div style="font-size:11.5px;color:#c5d3e3;margin-top:4px">Semua grafik <b>DATA CONTOH</b>, bukan harga pasar. Bentuk ini deskripsi kejadian di masa lalu, bukan prediksi dan bukan sinyal beli atau jual. Garis kuning putus-putus = level atau garis tren yang digambar. Batang di bawah chart = volume; tiap kartu menulis apa yang biasa diamati dari volume.</div>
{''.join(sec_html)}
<div class="bukti"><div class="lbl" style="margin-bottom:6px">Bukti · baca dengan hati-hati</div>
<b>Bulkowski, thepatternsite.com</b> (dibaca 26 Nov 2026): Head and shoulders top, break-even failure rate 19% dan rata-rata turun 16%, dari lebih dari 2.800 trade. Head and shoulders bottom, failure rate 11% dan rata-rata naik 45%, dari 3.197 trade. "Gagal" = harga tidak bergerak minimal 5% setelah breakout. Data saham AS, periode bull market saja, dan cara titik masuk dihitung tidak dijelaskan.<br>
<b>Savin, Weller, Zvingelis (Univ. Iowa, revisi Okt 2006)</b>: pada saham S&amp;P 500 dan Russell 2000 periode 1990 sampai 1999, pola head and shoulders diikuti penurunan harga relatif terhadap pasar. Namun strategi yang hanya memakai pola ini tidak terbukti menguntungkan untuk S&amp;P 500, dan buktinya lemah untuk Russell 2000. Sebagian daya prediksinya dijelaskan oleh efek momentum.<br>
Belum ada data untuk saham IDX. Pola lain belum dicek statistiknya.</div>
<div style="font-size:10px;color:#8aa0b8;margin-top:10px">Daftar bentuk dari slide kelas dan teks yang dikirim Ikhsan (sumber asli teks belum diketahui), ditambah Downtrend, Gap, Rising wedge, Falling wedge, dan Rounding bottom usulan Claude. Penjelasan dan catatan volume ditulis ulang dari pengetahuan umum dan belum diverifikasi ke buku.</div>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1440,"height":2160}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
"""
open(OUT, "w", encoding="utf-8").write(html)
print("ok", len(html), sum(len(i) for _, i in GRUP))
