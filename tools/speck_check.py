"""Specks in the 3D Kr maps (2026-12-04): confirm the cause and measure the effect on Q_bb.
Run on a compute node: python tools/speck_check.py  (IC_master env). Reads map3d, the zemrude input kDSTs,
and the sophronia_n100 0nubb hits. Prints numbers; writes nothing except work/speck_check.txt."""
import glob, os, sys, numpy as np, pandas as pd, tables as tb
from scipy.ndimage import generic_filter
sys.path.insert(0, os.path.abspath("."))
from icana import paths, fits
OUT = os.environ["ICA_OUT"]; KR = "20250626_Next100_50Kev_ELoff_Kr"; BB = "20250205_Next100_bb_300ev_ELoff"
PEAK = {"fibers": 26300, "pmts": 16900}; XYB = np.linspace(-500, 500, 101); DTB = np.linspace(20, 1187, 11)
QBB, Q_TRACK, DT_CUT, R_MD = 2457.8, 30, (20, 1187), 450

def fit_qbb(e, lo=0.985, hi=1.01):        # same as notebook 12
    h, b = np.histogram(e, np.arange(2000, 3000, 2.0)); m = b[np.argmax(np.convolve(h, np.ones(5), "same"))] + 1
    e = e[(e > lo * m) & (e < hi * m)]
    return fits.fit_peak(e, np.linspace(lo * m, hi * m, 60))

for det in ["fibers", "pmts"]:
    print(f"\n=========== {det}")
    with tb.open_file(f"{OUT}/zemrude_n100/{det}/g1050/{KR}.map3d.h5") as h: m = pd.DataFrame(h.root.krmap.krmap.read())
    m = m.sort_values(["k", "i", "j"]).reset_index(drop=True)
    mu = m.mu.values.reshape(10, 100, 100)
    med = np.stack([generic_filter(mu[k], np.nanmedian, size=3, mode="constant", cval=np.nan) for k in range(10)])
    m["med3"] = med.ravel(); m["dev"] = m.mu / m.med3 - 1; r = np.hypot(m.x, m.y)
    speck = (r < 450) & (m.dev.abs() > 0.05) & m.mu.notna()
    m["speck"] = speck
    print(f"specks (R<450, |dev from 3x3 median| > 5%): {speck.sum()} of {((r<450)&m.mu.notna()).sum()} voxels")

    # 1) cause: is a speck's mu at the midpoint of its events' range?
    fs = sorted(glob.glob(f"{OUT}/zemrude_n100/{det}/g1050/kdst_single_pair/{KR}_*.h5"))
    d = pd.concat([pd.read_hdf(f, "/DST/Events", columns=["X", "Y", "DT", "S2e", "R", "Nsipm"]) for f in fs], ignore_index=True)
    d = d[(d.DT > 20) & (d.DT < 1187) & (d.R < 500) & (d.Nsipm < 1000) & d.S2e.between(0.12*PEAK[det], 2.4*PEAK[det])
          & d.X.between(-500, 500) & d.Y.between(-500, 500)]
    d["i"] = np.digitize(d.X, XYB) - 1; d["j"] = np.digitize(d.Y, XYB) - 1; d["k"] = np.digitize(d.DT, DTB) - 1
    g = d.groupby(["k", "i", "j"]).S2e.agg(["min", "max", "median", "count"])
    s = m[m.speck].join(g, on=["k", "i", "j"]); s["mid"] = 0.5 * (s["min"] + s["max"])
    good = m[~m.speck & (r < 450) & m.mu.notna()].sample(2000, random_state=1).join(g, on=["k", "i", "j"])
    print(f"cause check, specks: |mu - (min+max)/2| / mu median {np.median(abs(s.mu/s.mid-1))*100:.2f} %, "
          f"|mu - median of events| / mu median {np.median(abs(s.mu/s['median']-1))*100:.2f} %")
    print(f"   specks with an event < 0.75x or > 1.25x their median: {np.mean((s['min'] < 0.75*s['median']) | (s['max'] > 1.25*s['median']))*100:.0f} %;"
          f" good voxels: {np.mean((good['min'] < 0.75*good['median']) | (good['max'] > 1.25*good['median']))*100:.0f} %")
    print(f"   median of events vs 3x3 median of the map, specks: {np.median(abs(s['median']/s.med3-1))*100:.2f} % (good voxels ~0.5 %)")

    # 2) effect on Q_bb: same events and cuts as notebook 12
    rows = []
    for f in paths.files("sophronia_n100", det, 1050, BB):
        with tb.open_file(f) as h:
            hits = pd.DataFrame(h.root.RECO.Events.read()); kd = pd.DataFrame(h.root.DST.Events.read())[["event", "nS1", "nS2"]]
        hits["r"] = np.hypot(hits.X, hits.Y)
        hi = np.clip(np.digitize(hits.X, XYB) - 1, 0, 99); hj = np.clip(np.digitize(hits.Y, XYB) - 1, 0, 99)
        hk = np.clip(np.digitize(hits.Z, DTB) - 1, 0, 9)
        vid = hk * 10000 + hi * 100 + hj
        hits["in_speck"] = m.speck.values[vid]
        # map with each speck replaced by its 3x3 median: scale the corrected energy by mu_old / mu_new
        scale = np.where(m.speck.values, m.mu.values / m.med3.values, 1.0)[vid]
        hits["Ec_fix"] = hits.Ec * scale
        gg, kk = hits.groupby("event"), hits[hits.Q >= Q_TRACK].groupby("event")
        ev = pd.DataFrame(dict(e=gg.Ec.sum()*1e3, e_fix=gg.Ec_fix.sum()*1e3, n_speck=gg.in_speck.sum(),
                               f_speck=hits.Ec.where(hits.in_speck, 0).groupby(hits.event).sum() / gg.Ec.sum(),
                               r_md=kk.r.max(), dt_min=kk.Z.min(), dt_max=kk.Z.max())).join(kd.groupby("event").first())
        rows.append(ev)
    ev = pd.concat(rows)
    sel = ev[(ev.nS1 == 1) & (ev.nS2 == 1) & (ev.dt_min > DT_CUT[0]) & (ev.dt_max < DT_CUT[1]) & (ev.r_md < R_MD)]
    w = sel.n_speck > 0
    print(f"Q_bb selected {len(sel)}: events with >= 1 hit in a speck {w.mean()*100:.1f} %; "
          f"energy fraction in speck hits (those events) median {sel.f_speck[w].median()*100:.2f} %")
    for name, e in [("all (as notebook 12)", sel.e), ("no speck hits", sel.e[~w]), ("with speck hits", sel.e[w]),
                    ("all, specks replaced by 3x3 median", sel.e_fix)]:
        f = fit_qbb(e.values)
        print(f"   {name:36s} n={len(e):5d}  FWHM {f['fwhm_pct']:.3f} +- {f['fwhm_pct_err']:.3f} %  peak {f['mu']:.1f} keV")
