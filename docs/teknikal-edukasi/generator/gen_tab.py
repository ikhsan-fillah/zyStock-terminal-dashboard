"""Gabungkan Pola, Stoch RSI, MACD jadi satu tab Teknikal dengan sub tab (seperti tab bar Detail saham)."""
import re
def parts(f):
    s=open(f,encoding='utf-8').read()
    st=re.search(r'<style>(.*?)</style>',s,re.S).group(1)
    body=s.split('</helmet>')[1].split('</x-dc>')[0].strip()
    return st,body
pst,pb=parts('Pola.dc.html'); _,rb=parts('Rsi.dc.html'); _,mb=parts('Macd.dc.html')
# 27 Nov: crosshair per kartu (permintaan Ikhsan), dari data JSON yang sama dengan app
import json, silang
_K=lambda f: json.load(open(f,encoding='utf-8'))['kartu']
pb,_d1=silang.pasang(pb,_K('contoh_chart.json'),silang._geom_chart,0)
rb,_d2=silang.pasang(rb,_K('contoh_stoch_rsi.json'),silang._geom_stoch,100)
mb,_d3=silang.pasang(mb,_K('contoh_macd.json'),silang._geom_macd,200)
DATA=silang.js({**_d1,**_d2,**_d3})
base=pst.replace('body{margin:0}','')
extra="""
.tr .grid{grid-template-columns:repeat(2,1fr)!important;gap:12px!important}
.tr .teks{min-height:0!important}
.tm .grid{grid-template-columns:repeat(3,1fr)!important;gap:10px!important}
.lb{paint-order:stroke;stroke:#111a26;stroke-width:4px;stroke-linejoin:round}
.root{padding-top:12px!important}
"""
NAV=[("MainOrbit.dc.html","Orbit"),("MainRevisi.dc.html","IHSG"),("Detail.dc.html","Detail saham"),("Swing.dc.html","Analisa swing"),("Berita.dc.html","Berita"),("Fundamental.dc.html","Fundamental")]
nav="".join(f'<a href="{h}" style="display:flex;align-items:center;padding:0 14px;font-size:12px">{t}</a>' for h,t in NAV)
html=f"""<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<title>zyStock — Teknikal</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@400;500;600&display=swap" rel="stylesheet">
<style>
body{{margin:0;background:#0A0E13}}
*{{scrollbar-width:none;-ms-overflow-style:none}}
*::-webkit-scrollbar{{display:none}}
a{{color:#93A1B3;text-decoration:none}}
a:hover{{color:#DCE4EE}}
button{{font-family:'IBM Plex Sans',sans-serif;cursor:pointer}}
button:focus-visible,a:focus-visible{{outline:2px solid #5AAEFF;outline-offset:1px}}
.mono{{font-family:'IBM Plex Mono',monospace;font-variant-numeric:tabular-nums}}
.tagx{{display:inline-flex;align-items:center;height:16px;padding:0 6px;border-radius:2px;font-size:10px;font-weight:600;letter-spacing:.04em;white-space:nowrap}}
{base}
{extra}
</style>
</helmet>
<div style="width:1440px;box-sizing:border-box;display:flex;flex-direction:column;background:#0A0E13;color:#DCE4EE;font-family:'IBM Plex Sans',sans-serif;font-size:12px">
<div style="height:40px;flex:none;display:flex;align-items:center;gap:14px;padding:0 10px;background:#0D1319;border-bottom:1px solid #222C38">
<div style="display:flex;align-items:baseline;gap:6px;width:150px"><span class="mono" style="font-size:15px;font-weight:600;color:#5AAEFF">zyStock</span><span style="font-size:10px;color:#7D8B9E">IDX</span></div>
<div style="flex:1"></div>
<span class="tagx" style="background:#3A2B0E;color:#F2B544">DATA CONTOH · MOCKUP</span>
</div>
<div style="height:30px;flex:none;display:flex;align-items:stretch;gap:2px;padding:0 10px;background:#0D1319;border-bottom:1px solid #222C38">
{nav}
<span style="display:flex;align-items:center;padding:0 14px;font-size:12px;font-weight:600;color:#DCE4EE;border-bottom:2px solid #5AAEFF">Teknikal</span>
<a href="Sistem.dc.html" style="display:flex;align-items:center;padding:0 14px;font-size:12px;margin-left:auto">Sistem desain</a>
</div>
<div style="padding:8px 6px 0 6px">
<div role="tablist" aria-label="Pilih materi teknikal" style="height:30px;flex:none;display:flex;align-items:stretch;gap:2px;padding:0 10px;background:#0D1319;border:1px solid #222C38;border-radius:4px">
<sc-for list="{{{{tabs}}}}" as="t" hint-placeholder-count="3"><button role="tab" onClick="{{{{t.pick}}}}" aria-selected="{{{{t.on}}}}" style="display:flex;align-items:center;gap:8px;padding:0 16px;background:transparent;border:0;border-bottom:2px solid {{{{t.bc}}}};font-size:12px;font-weight:{{{{t.fw}}}};color:{{{{t.fc}}}}">{{{{t.label}}}}</button></sc-for>
<span style="flex:1"></span>
<span style="display:flex;align-items:center;font-size:11px;color:#7D8B9E">{{{{hint}}}}</span>
</div>
</div>
<sc-if value="{{{{tChart}}}}" hint-placeholder-val="{{{{ true }}}}"><div class="tp">{pb}</div></sc-if>
<sc-if value="{{{{tRsi}}}}" hint-placeholder-val="{{{{ false }}}}"><div class="tr">{rb}</div></sc-if>
<sc-if value="{{{{tMacd}}}}" hint-placeholder-val="{{{{ false }}}}"><div class="tm">{mb}</div></sc-if>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1440,"height":3130}}}}'>
class Component extends DCLogic {{
dataKartu() {{ if(!this._dk) this._dk=__DATA__; return this._dk; }}
renderVals() {{
const s=this.state||{{}}; const cur=(s.tab==='rsi'||s.tab==='macd')?s.tab:'chart';
const def=[['chart','Chart'],['rsi','Stoch RSI'],['macd','MACD']];
const tabs=def.map(t=>{{const on=cur===t[0];return {{label:t[1],on:on,pick:()=>this.setState({{tab:t[0]}}),bc:on?'#5AAEFF':'transparent',fw:on?600:500,fc:on?'#DCE4EE':'#93A1B3'}};}});
const hint=cur==='chart'?'21 bentuk chart dan volume':(cur==='rsi'?'Zona, persilangan, dan 8 jenis divergensi':'Posisi nol, persilangan, histogram, divergensi, lag');
const D=this.dataKartu(); const ch={{}};
for (const key in D) {{
const g=D[key]; const slot=(g.w-8)/g.n; const on=(key===s.hc && s.hi!=null); const i=on?s.hi:0; const yi=g.yi[i];
ch[key]={{x:4+(i+0.5)*slot, op:on?0.9:0, opi:(on&&yi!=null)?0.9:0, yc:g.yc[i], yi:yi==null?0:yi, info:on?g.info[i]:'',
move:(e)=>{{const r=e.currentTarget.getBoundingClientRect(); if(!r.width) return; let k=Math.floor(((e.clientX-r.left)*g.w/r.width-4)/slot); if(k<0)k=0; if(k>g.n-1)k=g.n-1; const st=this.state||{{}}; if(st.hc!==key||st.hi!==k) this.setState({{hc:key,hi:k}});}},
leave:()=>{{const st=this.state||{{}}; if(st.hc===key) this.setState({{hc:null,hi:null}});}}}};
}}
return {{tabs:tabs,hint:hint,tChart:cur==='chart',tRsi:cur==='rsi',tMacd:cur==='macd',ch:ch}};
}}
}}
</script>
</body>
</html>
"""
html=html.replace('__DATA__',DATA)
open('TabTeknikal.dc.html','w',encoding='utf-8').write(html)
print(len(html))

# 27 Nov: artboard 7b, 7c, 7d disamakan dengan 7e (permintaan Ikhsan): kerangka app yang sama
# (bar atas, nav dengan Teknikal aktif, bilah sub tab), crosshair yang sama, isi kartu yang sama.
# Sub tab di artboard ini berupa link ke artboard sub tab lain. Hasil ditulis ke keluaran/,
# supaya Pola/Rsi/Macd.dc.html mentah dari gen7/gen_st2/gen_macd tetap jadi masukan script ini.
import os
os.makedirs('keluaran', exist_ok=True)
HAL=[('chart','Pola.dc.html','Chart',pb,'tp',_d1,'21 bentuk chart dan volume'),
     ('rsi','Rsi.dc.html','Stoch RSI',rb,'tr',_d2,'Zona, persilangan, dan 8 jenis divergensi'),
     ('macd','Macd.dc.html','MACD',mb,'tm',_d3,'Posisi nol, persilangan, histogram, divergensi, lag')]
kepala=html.split('<div role="tablist"')[0]
ekor_js=html.split('const D=this.dataKartu();')[1].split('return {tabs:')[0]
for kode,f,label,body,kls,dd,hint in HAL:
    tab=''.join(
        (f'<span role="tab" aria-selected="true" style="display:flex;align-items:center;padding:0 16px;border-bottom:2px solid #5AAEFF;font-size:12px;font-weight:600;color:#DCE4EE">{l}</span>'
         if k==kode else
         f'<a role="tab" aria-selected="false" href="{ff}" style="display:flex;align-items:center;padding:0 16px;border-bottom:2px solid transparent;font-size:12px;font-weight:500;color:#93A1B3">{l}</a>')
        for k,ff,l,*_ in HAL)
    h=(kepala+'<div role="tablist" aria-label="Pilih materi teknikal" style="height:30px;flex:none;display:flex;align-items:stretch;gap:2px;padding:0 10px;background:#0D1319;border:1px solid #222C38;border-radius:4px">\n'
       +tab+'\n<span style="flex:1"></span>\n'
       +f'<span style="display:flex;align-items:center;font-size:11px;color:#7D8B9E">{hint}</span>\n</div>\n</div>\n'
       +f'<div class="{kls}">{body}</div>\n</div>\n</x-dc>\n'
       +'<script type="text/x-dc" data-dc-script data-props=\'{"$preview":{"width":1440,"height":__TINGGI__}}\'>\n'
       +'class Component extends DCLogic {\n'
       +'dataKartu() { if(!this._dk) this._dk='+silang.js(dd)+'; return this._dk; }\n'
       +'renderVals() {\nconst s=this.state||{};\nconst D=this.dataKartu();'+ekor_js+'return {ch:ch};\n}\n}\n</script>\n</body>\n</html>\n')
    h=h.replace('<title>zyStock — Teknikal</title>',f'<title>zyStock — Teknikal · {label}</title>')
    TINGGI={'chart':3130,'rsi':3080,'macd':1940}[kode]
    h=h.replace('__TINGGI__',str(TINGGI))
    open(os.path.join('keluaran',f),'w',encoding='utf-8').write(h)
    print(f,len(h),h.count('onMouseMove'))
