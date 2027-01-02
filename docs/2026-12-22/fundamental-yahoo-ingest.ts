// Edge Function fundamental-yahoo-ingest (22 Des 2026, USULAN disetujui Ikhsan 22 Des): fundamental DASAR perkiraan
// dari Yahoo Finance untuk saham aktif watchlist dengan broker_collect=false (saham broker_collect dari Stockbit).
// Endpoint tanpa crumb: fundamentals-timeseries (laporan kuartal) dan chart (dividen, kurs). TIDAK memakai quoteSummary.
// PER, PBV, yield, market cap TIDAK disimpan: app menghitungnya dari close price_history.
// Aturan d: data tidak ada = null (tampil "-"), bukan 0. Dividen 0 hanya bila chart berhasil dan tidak ada dividen 1 tahun.
// Rahasia: header x-ingest-secret = INGEST_SECRET, atau x-cron-secret = rpc ml_cron_secret (cron).
// Body (opsional): { dry_run: true, tickers: ["BBRI"], limit: 20 }
import { createClient } from 'npm:@supabase/supabase-js@2';

const db = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
  auth: { persistSession: false },
});
const json = (b: unknown, status = 200) =>
  new Response(JSON.stringify(b), { status, headers: { 'Content-Type': 'application/json' } });
function samaAman(a: string, b: string): boolean {
  const x = new TextEncoder().encode(a);
  const y = new TextEncoder().encode(b);
  let d = x.length ^ y.length;
  for (let i = 0; i < Math.max(x.length, y.length); i++) d |= (x[i] ?? 0) ^ (y[i] ?? 0);
  return d === 0;
}

const H = { 'User-Agent': 'Mozilla/5.0' };
const TYPES = [
  'quarterlyNetIncome', 'quarterlyOperatingRevenue', 'quarterlyStockholdersEquity',
  'quarterlyTotalLiabilitiesNetMinorityInterest', 'quarterlyOrdinarySharesNumber', 'quarterlyShareIssued',
];
const SEKTOR_KEUANGAN = 'G'; // DER tidak ditampilkan untuk bank/keuangan (sama seperti Stockbit); USULAN

async function getJson(url: string): Promise<any | null> {
  for (let i = 0; i < 3; i++) {
    try {
      const r = await fetch(url, { headers: H });
      if (r.ok) return await r.json();
      if (r.status !== 429 && r.status < 500) return null;
    } catch (_) { /* coba lagi */ }
    await new Promise((s) => setTimeout(s, 800 * (i + 1)));
  }
  return null;
}

type Pt = { d: string; cur: string; v: number };
const iso = (ms: number) => new Date(ms).toISOString().slice(0, 10);
const kode = (d: string) => `${d.slice(0, 4)}-Q${Math.ceil(Number(d.slice(5, 7)) / 3)}`;
function kuartalLalu(d: string, n: number): string {
  const y = Number(d.slice(0, 4)); const m = Number(d.slice(5, 7)) - 3 * n;
  const t = new Date(Date.UTC(y, m, 0)); // hari terakhir bulan (m)
  return iso(t.getTime());
}

async function ambilLaporan(t: string): Promise<Record<string, Pt[]> | null> {
  const u = `https://query2.finance.yahoo.com/ws/fundamentals-timeseries/v1/finance/timeseries/${t}.JK?type=${TYPES.join(',')}&period1=1690000000&period2=${Math.floor(Date.now() / 1000) + 86400 * 30}`;
  const d = await getJson(u);
  const res = d?.timeseries?.result;
  if (!Array.isArray(res)) return null;
  const out: Record<string, Pt[]> = {};
  for (const x of res) {
    const k = x?.meta?.type?.[0];
    out[k] = (x[k] ?? []).filter((a: any) => a?.reportedValue && Number.isFinite(a.reportedValue.raw))
      .map((a: any) => ({ d: a.asOfDate, cur: a.currencyCode, v: a.reportedValue.raw }))
      .sort((p: Pt, q: Pt) => p.d.localeCompare(q.d));
  }
  return out;
}

async function ambilDividen(t: string): Promise<{ total: number; exDate: string | null } | null> {
  const d = await getJson(`https://query1.finance.yahoo.com/v8/finance/chart/${t}.JK?range=1y&interval=1d&events=div`);
  const r = d?.chart?.result?.[0];
  if (!r || r.meta?.currency !== 'IDR') return null;
  const ev = Object.values(r.events?.dividends ?? {}) as any[];
  const tgl = ev.map((e) => iso(e.date * 1000)).sort();
  return { total: ev.reduce((a, e) => a + Number(e.amount), 0), exDate: tgl.length ? tgl[tgl.length - 1] : null };
}

async function ambilKurs(): Promise<(d: string) => number | null> {
  const d = await getJson('https://query1.finance.yahoo.com/v8/finance/chart/USDIDR=X?range=2y&interval=1d');
  const r = d?.chart?.result?.[0];
  const m = new Map<string, number>();
  if (r?.timestamp) {
    const cl = r.indicators.quote[0].close;
    r.timestamp.forEach((ts: number, i: number) => { if (cl[i]) m.set(iso(ts * 1000), cl[i]); });
  }
  const tgl = [...m.keys()].sort();
  return (d0: string) => {
    let pilih: string | null = null;
    for (const k of tgl) { if (k <= d0) pilih = k; else break; }
    return pilih ? m.get(pilih)! : (tgl.length ? m.get(tgl[0])! : null);
  };
}

const num = (v: number | null | undefined, lo: number, hi: number) =>
  v != null && Number.isFinite(v) && v > lo && v < hi ? v : null;

async function proses(t: string, sektor: string | undefined, kurs: (d: string) => number | null, sekarang: string) {
  const lap = await ambilLaporan(t);
  if (!lap) return { t, status: 'galat_laporan' as const };
  const ni = lap.quarterlyNetIncome ?? [];
  const eq = lap.quarterlyStockholdersEquity ?? [];
  const sh = (lap.quarterlyOrdinarySharesNumber?.length ? lap.quarterlyOrdinarySharesNumber : lap.quarterlyShareIssued) ?? [];
  const li = lap.quarterlyTotalLiabilitiesNetMinorityInterest ?? [];
  const rev = lap.quarterlyOperatingRevenue ?? [];
  const terakhir = [ni.at(-1)?.d, eq.at(-1)?.d].filter(Boolean).sort().at(-1) as string | undefined;
  if (!terakhir) return { t, status: 'tanpa_data' as const };
  const cur = (eq.at(-1) ?? ni.at(-1))!.cur;
  const idr = cur === 'IDR';
  const periode = kode(eq.at(-1)?.d ?? terakhir);

  // laba TTM: 4 kuartal berurutan berakhir di kuartal laporan terbaru
  const niMap = new Map(ni.map((p) => [p.d, p.v]));
  const akhirNi = ni.at(-1)?.d;
  let ttm: number | null = null;
  if (akhirNi) {
    const qs = [0, 1, 2, 3].map((n) => kuartalLalu(akhirNi, n));
    if (qs.every((q) => niMap.has(q))) ttm = qs.reduce((a, q) => a + niMap.get(q)!, 0);
  }
  const ekuitas = eq.at(-1)?.v ?? null;
  const ekuitasOk = ekuitas != null && ekuitas > 0;
  const saham = sh.at(-1)?.v ?? null;
  const sahamOk = saham != null && saham > 0;
  const fx = idr ? 1 : (eq.at(-1) ? kurs(eq.at(-1)!.d) : null);

  const bvps = ekuitasOk && sahamOk && fx ? (ekuitas! * fx) / saham! : null;
  const eps = idr && ttm != null && sahamOk ? ttm / saham! : null; // EPS saham USD dikosongkan (butuh kurs periode laba)
  const roe = ekuitasOk && ttm != null ? num(ttm / ekuitas!, -5, 5) : null;
  const liab = li.find((p) => p.d === eq.at(-1)?.d)?.v ?? null;
  const der = sektor === SEKTOR_KEUANGAN || !ekuitasOk || liab == null ? null : num(liab / ekuitas!, -100, 100);
  const div = await ambilDividen(t);

  const inti = idr ? [eps, bvps, saham, roe] : [bvps, saham, roe];
  const snapshot = {
    ticker: t, periode_kode: periode, source: idr ? 'yahoo-timeseries' : 'yahoo-timeseries-kurs',
    captured_at: sekarang, kualitas: inti.every((v) => v != null) ? 'lengkap' : 'sebagian',
    eps_ttm: eps, nilai_buku_per_saham: bvps, saham_beredar: sahamOk ? saham : null, roe_ttm: roe, der,
    dividen_ttm: div ? div.total : null, dividen_ex_date: div ? div.exDate : null,
  };
  const revMap = new Map(rev.map((p) => [p.d, p.v]));
  const kuartal = idr ? ni.slice(-5).map((p) => ({
    ticker: t, periode_kode: kode(p.d), laba_bersih: p.v, pendapatan: revMap.get(p.d) ?? null,
    kualitas: revMap.has(p.d) ? 'lengkap' : 'sebagian', source: 'yahoo-timeseries', captured_at: sekarang,
  })) : [];
  return { t, status: 'ok' as const, snapshot, kuartal, mata_uang: cur };
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'gunakan POST' }, 405);
  const rahasia = Deno.env.get('INGEST_SECRET');
  let sah = !!rahasia && samaAman(req.headers.get('x-ingest-secret') ?? '', rahasia);
  if (!sah) {
    const cron = req.headers.get('x-cron-secret') ?? '';
    const { data: rc } = await db.rpc('ml_cron_secret');
    sah = !!cron && !!rc && samaAman(cron, rc as string);
  }
  if (!sah) return json({ error: 'unauthorized' }, 401);

  let b: any = {};
  try { const tx = await req.text(); if (tx) b = JSON.parse(tx); } catch { return json({ error: 'JSON tidak valid' }, 400); }

  const { data: wl, error: ew } = await db.from('watchlist').select('ticker').eq('is_active', true).eq('broker_collect', false);
  if (ew) return json({ error: `watchlist: ${ew.message}` }, 500);
  let daftar = [...new Set((wl ?? []).map((x: any) => x.ticker as string))].sort();
  if (Array.isArray(b.tickers)) daftar = daftar.filter((t) => b.tickers.includes(t));
  if (Number.isInteger(b.limit)) daftar = daftar.slice(0, b.limit);

  const { data: es } = await db.from('emiten_sektor').select('kode,sektor_id').in('kode', daftar);
  const sektor = new Map((es ?? []).map((x: any) => [x.kode as string, x.sektor_id as string]));
  const kurs = await ambilKurs();
  const sekarang = new Date().toISOString();

  const hasil: any[] = [];
  let idx = 0;
  await Promise.all(Array.from({ length: 6 }, async () => {
    while (idx < daftar.length) {
      const t = daftar[idx++];
      try { hasil.push(await proses(t, sektor.get(t), kurs, sekarang)); }
      catch (e) { hasil.push({ t, status: 'galat', ket: String(e) }); }
    }
  }));
  const ok = hasil.filter((h) => h.status === 'ok');
  const ringkas = {
    diminta: daftar.length, ok: ok.length,
    tanpa_data: hasil.filter((h) => h.status === 'tanpa_data').map((h) => h.t),
    galat: hasil.filter((h) => h.status.startsWith('galat')).map((h) => h.t),
    lengkap: ok.filter((h) => h.snapshot.kualitas === 'lengkap').length,
    pbv_bisa: ok.filter((h) => h.snapshot.nilai_buku_per_saham != null).length,
  };
  // PENGAMAN (22 Des 2026): baris bersumber Stockbit tidak pernah ditimpa. Yahoo hanya mengisi (ticker, periode) yang belum ada
  // atau yang sumbernya sudah Yahoo. Baris Stockbit yang dilewati dihitung di laporan.
  const tk = ok.map((h) => h.t);
  const { data: sbSnap, error: e1 } = await db.from('fundamental_snapshot').select('ticker,periode_kode').eq('source', 'stockbit-keystats').in('ticker', tk);
  if (e1) return json({ error: `cek snapshot stockbit: ${e1.message}`, ...ringkas }, 500);
  const { data: sbKuar, error: e2 } = await db.from('fundamental_kuartal').select('ticker,periode_kode').eq('source', 'stockbit-keystats').in('ticker', tk);
  if (e2) return json({ error: `cek kuartal stockbit: ${e2.message}`, ...ringkas }, 500);
  const kunciSnap = new Set((sbSnap ?? []).map((r: any) => `${r.ticker}|${r.periode_kode}`));
  const kunciKuar = new Set((sbKuar ?? []).map((r: any) => `${r.ticker}|${r.periode_kode}`));
  const snapTulis = ok.map((h) => h.snapshot).filter((r: any) => !kunciSnap.has(`${r.ticker}|${r.periode_kode}`));
  const kuartalSemua = ok.flatMap((h) => h.kuartal);
  const kuartal = kuartalSemua.filter((r: any) => !kunciKuar.has(`${r.ticker}|${r.periode_kode}`));
  const dilewati = {
    snapshot_stockbit: ok.length - snapTulis.length, kuartal_stockbit: kuartalSemua.length - kuartal.length,
  };
  if (b.dry_run === true) {
    return json({ dry_run: true, ...ringkas, dilewati, contoh: ok.slice(0, b.contoh ?? 5).map((h) => ({ ...h, kuartal: h.kuartal.slice(-2) })), semua: b.semua ? ok.map((h) => h.snapshot) : undefined });
  }
  for (let i = 0; i < snapTulis.length; i += 50) {
    const { error } = await db.from('fundamental_snapshot').upsert(snapTulis.slice(i, i + 50), { onConflict: 'ticker,periode_kode' });
    if (error) return json({ error: `snapshot: ${error.message}`, ...ringkas }, 500);
  }
  for (let i = 0; i < kuartal.length; i += 200) {
    const { error } = await db.from('fundamental_kuartal').upsert(kuartal.slice(i, i + 200), { onConflict: 'ticker,periode_kode' });
    if (error) return json({ error: `kuartal: ${error.message}`, ...ringkas }, 500);
  }
  return json({ status: 'tertulis', ...ringkas, dilewati, n_snapshot: snapTulis.length, n_kuartal: kuartal.length });
});
