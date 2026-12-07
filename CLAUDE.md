# IC_ANALYSIS: context for Claude on Hyperion

Marian's PhD (NEXT collaboration, 0νββ in Xe-136, high-pressure gas TPC). This repository reruns the 2025
NEXT-100 **WLS-fibers vs PMTs** simulation with Invisible Cities (IC), to compare the energy plane of
fibers (108 channels) with the PMTs (60), with Kr-83m (41.5 keV) and 0νββ (Q_bb = 2458 keV).
Read `README.md` for the layout. Work in English. Explain simply and step by step; don't overcomplicate.
**Before any notebook work, read `notebooks/CONTEXT.md`**: the physics, what each notebook does, how the
notebooks connect in the chain, and the guardrails that keep changes physical.

## Rules (Marian's, they override defaults)
- **Never launch a cluster job without permission.** Before any `sbatch`/`srun`/`salloc`/`submit.sh --submit`
  (tests too), describe it: what it runs, input → output, resources (tasks, CPUs, memory, time limit),
  expected duration, and ask. One approval covers one job. Do not chain steps (`--after`).
- Run the pipeline **one step at a time**: detsim → check → copy outputs to `/data` **from the login node**
  (compute nodes can't write `/data`; `tools/store.sh`) → hypathia → check → copy → dorothea.
- All jobs send start/end/fail emails (`--mail-type=BEGIN,END,FAIL`), already set in `slurm/*.slurm`.
- Never push. Marian commits herself (or with `/sess-wrapup` on her laptop). No Claude co-author lines.
- Do not invent results or references. Mark your own estimates as estimates.
- Don't run heavy work on the login node (`hyperion-login-01`); notebooks run on a compute node
  (VS Code job `slurm/vscode.slurm`). Kernels: **IC_ANALYSIS (IC-3.8)** (Marian's IC fork, `env.sh`) for 00–10;
  **IC_master (IC-3.13)** (upstream IC 939200b5 in `external/IC_master`, `env_master.sh`) for 11–12.
  Both conda envs live in `/scratch/marian/envs/` (home has a file-count quota).
- Never choose an IC/analysis setting yourself: cite a NEXT paper or config, or ask Marian.
- `.bashrc` prints `module: command not found`: harmless.

## Sample names
`1Kev`, `50Kev`, `100Kev` mean **thousands of events** (1Kev = 1000 events per file), not energy. `300ev` = 300 events.

## Pipeline
| Step | Input | Slicing | City / tool | Output |
|---|---|---|---|---|
| 0 slim | nexus `/data/marian/s2simulation/Kr/<sample>_<i>.next.h5` (57 GB) | one file per task | `tools/slim_nexus.py` | `Kr_slim/<sample>_<i>.next.h5` (0.05 GB) |
| 1 detsim | slim nexus file | 50 000 events/file → 5 chunks of 10 000 (`event_range`) | detsim: hits → electrons → drift → EL light → waveforms | `<sample>_<i>_<c>.detsim.h5` |
| 2 hypathia | detsim output | same chunks | hypathia: S1/S2 peak finding | `.hypathia.h5` (PMAPs) |
| 3 dorothea | hypathia output | same chunks | dorothea: Kr point reconstruction | `.dorothea.h5` (kDST) → `05_dorothea_kr` |
| 3' dorothea_n100 | Kr hypathia | same chunks | upstream dorothea, barycentre from SiPMs ≥ 10 pe | `.dorothea_n100.h5` |
| 4' zemrude | dorothea_n100 (one S1-S2 pair, `tools/kdst_single_pair.py`) | all files | `tools/zemrude.sh <det> <full\|half>`: 3D Kr map (x, y, drift time) | `zemrude_n100/<det>/g1050/<KR>.map3d.h5` (100×100×10, all files), `.map3dA.h5` (50×50×10, even files) |
| 5' sophronia_n100 | 0νββ hypathia | one file per task | upstream sophronia, 4 µs slices, hits SiPMs ≥ 5 pes, corrected with `map3d` | `.sophronia_n100.h5` → `12_qbb_n100` |

Steps with `'` (`*_n100`) are the final NEXT-100 reconstruction; `pipeline.sh` sources `env_master.sh` for them.
Simulation (0–2) is shared by both chains. Old chain on the 0νββ: sophronia → esmeralda with the ICAROS 2D map (08–10).

Outputs (since 2026-11-25): `<root>/<city>/<fibers|pmts>/g<EL_GAIN>/<sample>_<i>[_<c>].<city>.h5`, root = `$ICA_OUT`
(/scratch, jobs write) or `$ICA_STORE` (/data, after `tools/store.sh`). `g365/` = copies of the 2025 runs. See README.
Chunks: `run_city.slurm` with `--export=ALL,EL_GAIN=1050,ICA_NCHUNK=5,ICA_CHUNK_EVENTS=10000`; array task t →
file i = (t-1)/5+1, chunk c = (t-1)%5, events [c·10000, (c+1)·10000).

## Why slim files (important)
Every IC city ends with `components.copy_mc_info` → `mcinfo_io.read_mc_tables`, which loads the input's MC
tables **whole** into pandas. In the EL-off Kr files `/MC/particles` has 93M rows (56.5 GB), 99.7 % `ie-`
(ionization electrons tracked by nexus). The 2026-11-18 run (jobs 8043384–8043420, 12 GB/task) died of
OUT_OF_MEMORY at the end of detsim; 2025 jobs had asked for 200 GB – 2 TB. Detsim only reads `/MC/hits`
(`MC_hits_from_files` → `load_mchits_df`), so `slim_nexus.py` drops only the `ie-` rows (keeps the 253k
`e-`/`gamma` rows and every other table, checks row counts and events). IC itself is not modified.
Explained in `notebooks/03_detsim.ipynb`, section "Slim nexus inputs and reading in chunks".

## Settings of the new runs (choice A)
EL gain 1050 ph/e (nexus yield at 10 bar, 1.3 kV/cm/bar), diffusion 1.072 / 0.267 mm/√cm (Simón 2018 scaled
to 10 bar), lifetime 12 ms. The 2025 runs used gain 365 and IC-default diffusion 1.20 / 0.30.
2025 fibers Kr result (reproduced): 3.84 % FWHM after lifetime correction, τ = 12.44 ms, 5165 events, R < 30 mm.
Fiber S1 in detsim is a placeholder (60 PMT S1 waveforms copied into 108 channels): see 03 and 07.

## Status (2026-12-04)
- The whole pipeline is DONE for both detectors at gain 1050 (Kr 2 M decays: detsim → hypathia → dorothea_n100 →
  zemrude; 0νββ 42 × 300 events: detsim → hypathia → sophronia_n100). Outputs copied to /data.
- Final results: Kr 41.5 keV, R < 400 mm, half map on odd files: fibers 3.24 %, PMTs 3.57 % FWHM (11).
  Q_bb (Maneiro2026 cuts): fibers 0.592 ± 0.005 %, PMTs 0.704 ± 0.009 % FWHM (12). These numbers are in the thesis
  draft: if a change moves them, tell Marian and write the new value in the notebook's Notes cell.
- 2026-12-04 specks: ~0.6 % of the Gaussian-fit voxels failed (IC gauss_seed starts at the midpoint of the voxel range;
  tools/speck_check.py). Maps rebuilt with zemrude fit_function = median (`FIT=median tools/zemrude.sh`, files `*_med.h5`),
  0nubb rerun as `sophronia_n100med`; since 2026-12-08 notebooks 11 and 12 use the median maps (Gaussian-map versions kept as `11_*_gaussian.ipynb`, `12_*_gaussian.ipynb`).
  Median-map results: Kr R < 400 half map 3.21 / 3.54 %; Q_bb 0.549 +- 0.005 / 0.652 +- 0.008 % (fibers / PMTs).
  Marian has not yet approved switching the thesis numbers; the Gaussian-map outputs are kept.
- Marian is now writing the thesis chapter; notebook work is mostly plots (fits, splitting, units, style).
- Technical facts still useful: `submit.sh` has `--chunks NxE`, `--mem`, `--time` (Kr runs used `--chunks 5x10000`).
  Detsim output `evt_number` = 7 × nexus event_id (normal IC, max_subevt = 7). Kr event numbers repeat across
  files: unique id = event + (file×10 + chunk)×1e6.
- 2026-11-25: layout changed to `<city>/<det>/g<gain>/` (Marian's choice); all gain-1050 outputs moved on /data,
  2025 outputs copied to `g365/`. `pipeline.sh` reads the previous step from /data when stored there; `submit.sh`
  counts outputs already on /data as done. Notebooks: one "change only this cell" (`SAMPLE`, `GAIN`, `FILE`, `CHUNK`),
  files found with `paths.file` / `paths.files`, `paths.show()` lists what exists. `USE_NEW`, `old_files`, `new_files` removed.
- `icana/paths`: `file_index` / `chunk_index` handle chunk files `<sample>_<i>_<c>`; `EL_GAIN` defaults to 1050.
- Plots: `icana/plots.py` reproduces the 2025 notebook plots (`set_style`, `hits_projections`, `waveforms`,
  `fib_vs_pmt`, `save` → `work/figures/*.pdf`). Also `pmap`, `dst_overview`, `dst_compare`, `peak_fit`,
  `lifetime`, `peak_in_z_slices`. In 03, 04 and 05 (section "Plots (2025 style)", `SAVE = True` saves them).
- Job names: `<city>_<detector>` from submit.sh (e.g. `detsim_fibers`), `slim_nexus`, `notebook`, `vscode`.

## Notebooks (one per step; header cell says purpose, inputs, checks)
Full description, physics and guardrails: `notebooks/CONTEXT.md`.
00 inventory · 01 nexus inputs · 02 light tables · 03 detsim · 04 hypathia · 05 dorothea Kr (2D, lifetime fit) ·
06 Q_bb simplified + true-position limit · 07 fiber S1 vs dark counts · 08 ICAROS 2D map · 09 sophronia hits ·
10 esmeralda Q_bb · 11 Kr 3D map validation (zemrude, half vs full map) · 12 Q_bb with the NEXT-100 method.
`GAIN = 365` reads the 2025 outputs, `1050` the new ones.
Executed copies: `sbatch slurm/run_notebook.slurm notebooks/<nb>` (ask first) → `work/executed/`.
