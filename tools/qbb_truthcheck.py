# Split the bias: K at the true centroid of each ~1 mm z-slice (cause 1 = spread within the slice)
# vs K averaged over the true hits. Light table = true response. Plus robust fits.
import sys, numpy as np, pandas as pd
sys.path.insert(0, "/scratch/marian/IC_ANALYSIS")
from icana import qbb, paths, fits
S, G, TAU = "20250205_Next100_bb_300ev_ELoff", 1050, 12000.0
def fit(e):
    h, b = np.histogram(e, np.arange(2000, 3000, 2.0)); m = b[np.argmax(np.convolve(h, np.ones(5), "same"))]
    f = fits.fit_peak(e, np.linspace(0.985*m, 1.01*m, 60)); return f["mu"], f["fwhm_pct"], f["fwhm_pct_err"]
for det in ["fibers", "pmts"]:
    lt = qbb.lce_map(det); rows = []
    for f in paths.files("hypathia", det, G, S):
        ev = qbb.file_events(f, det, G, TAU)
        h = pd.read_hdf(f, "/MC/hits"); h = h[h.label == "ACTIVE"].copy()
        h["k"] = lt(h.x.values, h.y.values); h["Ek"] = h.energy*h.k
        h["xE"], h["yE"] = h.x*h.energy, h.y*h.energy
        out = {"Kt_true": h.groupby("event_id").Ek.sum()/h.groupby("event_id").energy.sum()}
        for w in [1.0, 5.0]:
            h["zb"] = np.floor(h.z/w)
            s = h.groupby(["event_id", "zb"])[["energy", "xE", "yE"]].sum()
            s["k"] = lt((s.xE/s.energy).values, (s.yE/s.energy).values)
            s["Ek"] = s.energy*s.k
            g = s.groupby(level=0)
            out[f"Kcent_{w:g}mm"] = g.Ek.sum()/g.energy.sum()
        ev = ev.join(pd.DataFrame(out), on="event_id"); rows.append(ev)
    ev = pd.concat(rows, ignore_index=True)
    ev["Kt_used"] = ev.e_lt/ev.e_table
    sel = (ev.n_s1>0)&(ev.n_s2>0)&(ev.z_min>20)&(ev.z_max<1167)
    c = ev[sel & (ev.e_true>2450) & (ev.r_max<480)]
    g = c.groupby(pd.cut(c.r_true_max, [0,150,250,300,330,350,375,400,450]))
    t = pd.DataFrame({"n": g.size(),
        "cent1mm/true": g.apply(lambda x: (x["Kcent_1mm"]/x.Kt_true).median()),
        "cent5mm/true": g.apply(lambda x: (x["Kcent_5mm"]/x.Kt_true).median()),
        "used/true": g.apply(lambda x: (x.Kt_used/x.Kt_true).median()),
        "used/cent1mm": g.apply(lambda x: (x.Kt_used/x["Kcent_1mm"]).median())})
    print(f"\n=== {det}  (light table K; ratios > 1 mean the energy comes out too low)"); print(t.round(4).to_string())
    sk = 41.5/qbb.kr_centre(det, G, TAU)
    for R in [400, 320]:
        s = ev[sel & (ev.r_max < R)]
        cols = {"e_kr (barycentre, Kr map)": s.e_kr*sk, "e_table (barycentre, table)": s.e_table*sk,
                "e_kr_hits (per SiPM, IC-like)": s.e_kr_hits*sk, "oracle: e_lt/K_true (table)": s.e_lt/s.Kt_true*sk}
        for k, e in cols.items():
            mu, fw, er = fit(e.values); print(f"R<{R} n={len(s)} {k:32s} peak={mu:7.1f} keV FWHM={fw:.3f} +- {er:.3f} %")
