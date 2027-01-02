"""Langkah terakhir: salin teks pengantar, panel Sumber/Bukti, dan catatan kaki dari artboard HTML ke JSON.
Urutan lengkap: python3 gen7.py; python3 gen_st2.py; python3 gen_macd.py; python3 tambah_teks.py"""
import re,json,html as H
def extract(fn):
    s=open(fn,encoding='utf-8').read(); body=s.split('</helmet>')[1]
    intro=re.search(r'margin-top:4px">(.*?)</div>',body,re.S).group(1)
    bukti=re.search(r'<div class="bukti">(.*?)</div>\s*(<div style="font-size:10px[^>]*>(.*?)</div>)?\s*</div>\s*</x-dc>',body,re.S)
    b=bukti.group(1); kaki=bukti.group(3)
    lbl=re.search(r'<div class="lbl"[^>]*>(.*?)</div>',b).group(1)
    b=re.sub(r'<div class="lbl"[^>]*>.*?</div>','',b)
    clean=lambda t:H.unescape(re.sub(r'<[^>]+>','',t)).strip()
    sumber=[]
    for p in [p.strip() for p in b.split('<br>') if p.strip()]:
        m=re.match(r'<b>(.*?)</b>(.*)',p,re.S)
        sumber.append({"judul":clean(m.group(1)) if m else None,"isi":clean(m.group(2) if m else p)})
    return dict(pengantar=clean(intro),judulPanelSumber=clean(lbl),sumber=sumber,catatanKaki=clean(kaki) if kaki else None)
for fn,js in [('Pola.dc.html','contoh_chart.json'),('Rsi.dc.html','contoh_stoch_rsi.json'),('Macd.dc.html','contoh_macd.json')]:
    x=extract(fn); d=json.load(open(js,encoding='utf-8'))
    nd={"versi":d["versi"],"subTab":d["subTab"],"judul":d["judul"],"catatan":d["catatan"],**x,"kartu":d["kartu"]}
    json.dump(nd,open(js,'w',encoding='utf-8'),ensure_ascii=False,separators=(",",":"))
    print("ok",js)
