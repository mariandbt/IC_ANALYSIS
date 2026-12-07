# Notebooks: physics context for Claude (written 2026-12-04)

Read this before changing any notebook. Marian will ask for things like "add a fit", "split this plot",
"show it in pes too". Do what she asks, and keep the physics right. If a request would give a
non-physical result (see "Guardrails"), say why in one or two plain sentences and propose the physical
version. Never change an analysis setting (cut, binning, threshold, fit window, map, normalisation)
on your own: ask her, or cite where the value comes from (a NEXT paper or config).
Settings and sources: `/home/marian/TESIS_PhD/LaTex/_backstage/notes/2026-12-02-next100-settings.md`
(on her laptop; ask her if you need it). Results: `.../notes/2026-12-02-qbb-ic-chain.md`.

## The physics in five lines
- NEXT-100: high-pressure xenon gas TPC (10 bar). A particle ionises the gas: prompt light (S1) gives t0.
  The electrons drift to the anode (1 mm/us), where the EL region makes much more light (S2).
  Drift time x drift velocity = z. The S2 light measures the energy; the SiPM plane at the anode gives (x, y).
- Marian's thesis question: replace the 60 PMTs of the energy plane with a barrel of WLS fibers
  (18 panels, 3060 Y11 fibers, 108 SiPM channels) and compare the energy resolution.
- Calibration: Kr-83m (41.55 keV) spread through the gas. The S2 of the same 41.55 keV changes with (x, y)
  (geometry: how much light reaches the sensors) and with drift time (electrons lost to attachment,
  lifetime 12 ms in the simulation). A correction map built from Kr removes both.
- Physics target: 0nubb events at Q_bb = 2458 keV. These are long tracks (cm), not points. Each piece (hit) is
  corrected with the map at its own position; the event energy is the sum of the corrected hits.
- Figure of merit: energy resolution = FWHM / peak position, in %. FWHM = 2.355 sigma of a Gaussian fit to the peak.
  Statistical scaling with energy: resolution ~ E^-1/2 (used to extrapolate Kr to Q_bb: x sqrt(41.55/2458) = x 0.130).

## Two IC versions, two kernels
- Simulation (detsim, hypathia, and the 2D-map reconstruction 05, 06, 08-10): Marian's IC fork, Python 3.8, kernel IC_ANALYSIS (IC-3.8).
- Final reconstruction (`*_n100` steps, notebooks 11 and 12): upstream IC 939200b5 in `external/IC_master`,
  Python 3.13, kernel IC_master. Settings from NEXT-100 papers (Maneiro2026, NEXT-100 Kr paper).
- IC energies are stored in MeV (`Ec`, `E` of hits); convert with x 1e3 or `units.keV`. Raw S2 is in pes
  (photoelectrons). "pes" plots and "keV" plots of the same events must give the same FWHM/mu.

## Notebook by notebook (what it is for, what physics it shows)
- 00 inventory: which files exist, readable, and the detsim settings stored in each one. No physics result.
- 01 nexus inputs: true energy deposits (41.5 keV Kr, 2458 keV 0nubb), positions, generator settings.
- 02 light tables: probability that a photon made in the EL at (x, y) reaches each sensor (LCE).
  Predicts the fiber/PMT light ratio before any simulation (measured later: 1.56).
- 03 detsim: waveforms after the detector simulation. Fiber S1 is a PLACEHOLDER (PMT S1 copied), so fiber S1 is
  not physical: do not interpret it.
- 04 hypathia: peak finding (S1, S2 = PMaps). Counts of peaks, energies, lost events.
- 05 dorothea Kr (2D view, lifetime fit): Kr as point events; lifetime fit (exp of S2e vs drift time) and correction;
  resolution vs radius. Also a section with the half-map (map A on odd files).
- 06 Q_bb simplified: own correction per S2 slice; also the "true-position limit" (correction at the TRUE
  positions = best possible with this map, only light statistics left).
- 07 fiber S1 from nexus vs SiPM dark counts (exploratory; not part of the final chain).
- 08 ICAROS 2D map (NEXT-White method): per (x, y) bin, exponential fit in z gives e0 and lifetime.
- 09 sophronia hits (1 us slices, 2D map) / 10 esmeralda Q_bb with the 2D-map chain.
- 11 Kr 3D map validation (FINAL method): zemrude 3D map in (x, y, drift time), 100 x 100 x 10 voxels
  (full map, all Kr files) and 50 x 50 x 10 (half map A, even files only). E(keV) = S2 / S0(voxel) x 41.55,
  nearest voxel (IC `apply_3Dmap`, as Maneiro2026). Two tests on the ODD files:
  * half map = independent test (the map never saw these events) -> the honest Kr resolution.
  * full map = closure (the map contains these events) -> biased optimistic, for comparison only.
  Results at R < 400 mm (median maps): half 3.21 % (fibers) / 3.54 % (PMTs); closure 2.97 / 3.25 %.
- 12 Q_bb with the NEXT-100 method (FINAL): sophronia_n100 hits (4 us slices, SiPMs >= 5 pes, each hit corrected
  with the full 3D map). Event energy = sum of corrected hits. Cuts (Maneiro2026): one S1 and one S2; drift time
  20-1187 us; r_md < 450 mm, r_md = largest radius of the track hits, track hits = hits with Q >= 30 pes
  (edge SiPMs get 5-20 pes of stray light, which would fake a large radius).
  Results (median maps, sophronia_n100med): fibers 0.549 +- 0.005 %, PMTs 0.652 +- 0.008 % FWHM; peak/Q_bb 0.9997 / 1.0005. Since 2026-12-08 notebooks 11 and 12 ARE the median versions; the Gaussian-map ones are 11_/12_..._gaussian.ipynb (reference only).

## Median maps (2026-12-04)
The Gaussian voxel fits of zemrude fail in ~0.6 % of voxels ("specks": IC starts each fit at the midpoint of the voxel's
S2 range, so one far event breaks it; `tools/speck_check.py`). Maps rebuilt with `fit_function = median` (`*_med.h5`),
0nubb hits rerun as `sophronia_n100med`. Copies `11_kr_3dmap_validation_median.ipynb` and `12_qbb_n100_median.ipynb`
use them: Kr 3.21 / 3.54 %, Q_bb 0.549 / 0.652 % (fibers / PMTs). Do not mix Gaussian-map and median-map numbers.

## How the notebooks connect (one chain, not old vs new)
The notebooks work together; know which step feeds which before changing anything.
- 01 → 04 are the simulation, SHARED by everything after: same detsim/hypathia files feed both reconstructions.
- Kr branch: 04 → 05 (dorothea, 2D/lifetime view of the Kr) and 04 → dorothea_n100 → 11 (3D map). 05 also gives
  the per-radius Kr behaviour and the lifetime check (12 ms) that justify the 3D-map choices in 11.
- 0nubb branch: 04 → 06 (simplified, gives the TRUE-POSITION LIMIT used as reference in 12) and
  04 → sophronia_n100 → 12 (final Q_bb). 08 → 09 → 10 is the same 0nubb branch with the 2D map: the
  2D-vs-3D comparison of the correction method comes from 10 vs 12.
- The final thesis numbers come from 11 (Kr) and 12 (Q_bb); 02, 05, 06 and 10 give the references they are compared with.
- A change upstream (e.g. a cut in 05 or a map in 11) can change numbers downstream (12): say so when it happens.

## Words Marian may use
- closure: test a map on the same events used to build it (looks better than reality).
- independent / half-and-half: build on half the files, test on the other half.
- true-position limit: resolution if the hits were corrected at their true positions.
- efficiency: fraction of events kept by the cuts; purity: fraction of kept events that truly deposited
  ~Q_bb in the gas (truth from /MC/hits).
- r_md cut: the fiducial radius cut on the largest track radius.

## Guardrails (what would be non-physical or wrong)
1. Fits: `fits.fit_peak` seeds the Gaussian from the mean and std of the values it receives. ALWAYS pass only the
   values inside the fit window (`e[(e > lo) & (e < hi)]`), or the fit drifts to the tail. Fit windows used:
   Kr 0.85-1.12 x peak; Q_bb -1.5 % / +1 % around the mode. Changing the window is an analysis choice: ask.
2. One Gaussian on the photopeak only. Do not include the low-energy tail (escapes, partial deposits) in the fit.
   If she wants the tail described, propose Gaussian + a separate background term and say it changes the FWHM definition.
3. Resolution is FWHM/mu in %. Never compare resolutions at different energies without the E^-1/2 scaling.
4. Never use the full map to quote the Kr resolution (closure). The independent number is the half map on odd files.
5. Never apply a map built on one detector (fibers/pmts) to the other, or of one EL gain to another (g365 vs g1050).
6. The energy scale comes only from Kr (41.55 keV per voxel). Nothing is fitted or rescaled at Q_bb: the peak position
   at Q_bb is a RESULT (linearity test), never something to force to 2458.
7. Keep nearest-voxel correction (Maneiro's method, Marian's decision). Interpolation was tested and set aside.
8. Cuts, thresholds and binnings come from papers/configs (Maneiro2026, NEXT-100 Kr paper, NEXT-100 esmeralda template).
   Do not invent or tune them to improve the number. Showing a scan (e.g. resolution vs R) is fine; picking a new
   value is Marian's decision.
9. Errors: fit errors from the covariance (statistical). Do not add or quote systematics unless she asks.
10. Event IDs repeat across files: when merging files, use a unique id (event + file offset) before groupby.
11. pandas: `df.map` is a method; use `df["map"]` for a column named map (this left a plot empty once).
    Also `observed=False` in groupby on pd.cut, decode bytes labels from HDF5.
12. Heavy cells (applying the 3D map to ~1 M Kr events, reading 2 x 200 files) run on a compute node (her VS Code
    job), never on the login node. Ask before launching any slurm job.
13. Plot changes (split, overlay, units, colours, labels) are free; keep the same events, cuts and fit in each panel,
    and say in the title which map / cut / units each panel uses.
