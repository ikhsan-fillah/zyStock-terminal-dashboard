import re,sys,statistics as st
for f in sys.argv[1:]:
    t=open(f).read()
    svgs=re.findall(r'<svg width="(\d+)" height="(\d+)".*?</svg>',t,re.S)
    blok=re.findall(r'(<svg width="\d+" height="\d+".*?</svg>)',t,re.S)
    meds=[];bws=[]
    for b in blok:
        w=re.findall(r'<line x1="([\d.]+)" x2="\1" y1="([\d.]+)" y2="([\d.]+)" stroke="[^"]+"/>',b)
        if len(w)<5: continue
        h=[float(c)-float(bb) for _,bb,c in w]
        r=re.findall(r'<rect x="[\d.]+" y="[\d.]+" width="([\d.]+)" height="[\d.]+" fill="[^"]+"/>',b)
        meds.append(round(st.median(h),1)); bws.append(st.median([float(x) for x in r]) if r else 0)
    print(f.split('/')[-1], 'n',len(meds),'median min',min(meds),'max',max(meds),'bw',sorted(set(bws)))
    print('   ',meds)
