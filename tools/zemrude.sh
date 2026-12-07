#!/bin/bash
# 3D Kr map of one detector with zemrude (upstream IC), from the dorothea_n100 kDSTs.
#   bash tools/zemrude.sh <fibers|pmts> [full|half] [sample]
#   FIT=median bash tools/zemrude.sh ...  -> fit_function = median, outputs <tag>_med (default FIT=gaussian, outputs as before)
# full: all Kr files, 100 x 100 x 10 (map for Q_bb). half: even files only, 50 x 50 x 10 (validation on the odd files)      on a compute node (VS Code job or srun), not the login node
set -euo pipefail
cd "$(dirname "$0")/.."; source env.sh >/dev/null; source env_master.sh >/dev/null
DET=$1; MODE=${2:-full}; SAMPLE=${3:-20250626_Next100_50Kev_ELoff_Kr}
case $MODE in full) NXY=100; TAG=map3d;; half) NXY=50; TAG=map3dA;; *) echo "full or half"; exit 1;; esac
FIT=${FIT:-gaussian}; case $FIT in gaussian) ;; median) TAG=${TAG}_med;; *) echo "FIT must be gaussian or median"; exit 1;; esac
# Kr centre peaks at gain 1050 (05/08): fibers ~26 300 pes, PMTs ~16 900 pes. Window 0.12-2.4 x peak (zemrude_mc relative)
case $DET in fibers) PEAK=26300;; pmts) PEAK=16900;; *) echo "fibers or pmts"; exit 1;; esac
LOW=$(python -c "print(round(0.12*$PEAK))"); HIGH=$(python -c "print(round(2.4*$PEAK))")
PLO=$(python -c "print(round(4e3/8500*$PEAK))"); PHI=$(python -c "print(round(1.4e4/8500*$PEAK))")
IN_DIR="$ICA_OUT/dorothea_n100/$DET/g$EL_GAIN"; [ -d "$IN_DIR" ] || IN_DIR="$ICA_STORE/dorothea_n100/$DET/g$EL_GAIN"
SEL_DIR="$ICA_OUT/zemrude_n100/$DET/g$EL_GAIN/kdst_single_pair"
python tools/kdst_single_pair.py "$IN_DIR" "$SEL_DIR"
PATTERN="${SAMPLE}_*.h5"; [ $MODE = half ] && PATTERN="${SAMPLE}_*[02468]_[0-9].dorothea_n100.h5"   # even file numbers
OUT_DIR="$ICA_OUT/zemrude_n100/$DET/g$EL_GAIN"; OUT="$OUT_DIR/$SAMPLE.$TAG.h5"; mkdir -p "$OUT_DIR" work/configs
CONF=work/configs/${SAMPLE}_${DET}_g${EL_GAIN}_zemrude_n100_${MODE}_$FIT.conf
sed -e "s|@IN@|$SEL_DIR/$PATTERN|" -e "s|@OUT@|$OUT.part|" -e "s|@PLOTS@|$OUT_DIR/plots_${MODE}_$FIT|" -e "s|@XY_NBINS@|$NXY|" -e "s|@FIT@|$FIT|" -e "s|@PREMAP@|$ICDIR/database/test_data/preliminary_map_15502.h5|" -e "s|@S2E_LOW@|$LOW|" \
    -e "s|@S2E_HIGH@|$HIGH|" -e "s|@S2E_PLOT_LOW@|$PLO|" -e "s|@S2E_PLOT_HIGH@|$PHI|" config/zemrude_n100.conf.template > "$CONF"
echo "zemrude $DET $MODE fit=$FIT ($NXY x $NXY x 10, files $PATTERN): S2e window $LOW-$HIGH pes -> $OUT"
city zemrude "$CONF" && mv "$OUT.part" "$OUT" && ls -la "$OUT"
