"""Copy dorothea_n100 kDSTs keeping only events with one S1 and one S2 and making event numbers unique across files
(nexus event ids restart in every file; zemrude's select_1S1_1S2 counts rows per event number over all files).
Offset: event += (file * 10 + chunk) * 1 000 000 (evt_number < 350 000 in a chunk). (NEXT-100 Kr paper, arXiv:2511.01710 sec. 3.3:
"only events with a single S1-S2 peak pair are retained"). All other tables are copied unchanged.
    python tools/kdst_single_pair.py <in_dir> <out_dir>"""
import sys, glob, os, tables as tb
ind, outd = sys.argv[1], sys.argv[2]; os.makedirs(outd, exist_ok=True)
nin = nout = 0
for f in sorted(glob.glob(os.path.join(ind, "*.h5"))):
    o = os.path.join(outd, os.path.basename(f))
    with tb.open_file(f) as h, tb.open_file(o + ".part", "w", filters=tb.Filters(complib="zlib", complevel=4)) as g:
        for grp in h.root._v_groups.values():
            if grp._v_name != "DST": h.copy_node(grp, g.root, recursive=True)
        ev = h.root.DST.Events; rows = ev.read_where("(nS1 == 1) & (nS2 == 1)")
        i, c = [int(x) for x in os.path.basename(f).split(".")[0].split("_")[-2:]]
        rows["event"] += (i * 10 + c) * 1_000_000
        gd = g.create_group("/", "DST"); t = g.create_table(gd, "Events", ev.description, ev.title)
        t.append(rows); t.flush(); nin += ev.nrows; nout += len(rows)
    os.replace(o + ".part", o)
print(f"{nin} kDST rows in, {nout} with nS1 = nS2 = 1 ({nout/nin*100:.1f} %) -> {outd}")
