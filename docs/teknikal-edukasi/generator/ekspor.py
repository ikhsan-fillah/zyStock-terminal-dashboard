"""Ekspor kartu contoh tab Teknikal ke JSON untuk aset app. DATA CONTOH, bukan harga pasar."""
import json, re
PERAN={"#3DDC97":"naik","#FF6B6B":"turun","#5AAEFF":"netral","#E8B04B":"perhatian"}
def slug(j): return re.sub(r'[^a-z0-9]+','-',j.lower()).strip('-')
def r4(x): return None if x is None else round(x,4)
def bar(d):
    return [[r4(d["o"][i]),r4(d["h"][i]),r4(d["l"][i]),r4(d["c"][i]),round(d["v"][i],3)] for i in range(len(d["c"]))]
def tulis(path, sub_tab, judul_halaman, kartu):
    out={"versi":1,"subTab":sub_tab,"judul":judul_halaman,
         "catatan":"DATA CONTOH acak-tetap dari script generator. Bukan harga pasar, bukan sinyal. Harga tanpa satuan, jangan diberi label sumbu atau dibulatkan ke tick IDX.",
         "kartu":kartu}
    with open(path,"w",encoding="utf-8") as f: json.dump(out,f,ensure_ascii=False,separators=(",",":"))
    return len(kartu)
