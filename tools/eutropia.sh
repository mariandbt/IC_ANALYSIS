#!/bin/bash
# Build the PSF of one detector with eutropia from the sophronia_psf Kr hits (all files in one run).
#   bash tools/eutropia.sh <fibers|pmts> [sample]      run it on a compute node (VS Code job or srun), not the login node
set -euo pipefail
cd "$(dirname "$0")/.."; source env.sh >/dev/null; source pipeline.sh
DET=$1; SAMPLE=${2:-20250626_Next100_50Kev_ELoff_Kr}
case $DET in fibers) DB=next100fibers;; pmts) DB=next100;; *) echo "fibers or pmts"; exit 1;; esac
IN="$ICA_OUT/sophronia_psf/$DET/g$EL_GAIN/${SAMPLE}_*.sophronia_psf.h5"
OUT_DIR="$ICA_OUT/eutropia/$DET/g$EL_GAIN"; OUT="$OUT_DIR/$SAMPLE.eutropia.h5"; mkdir -p "$OUT_DIR" work/configs
CONF=work/configs/${SAMPLE}_${DET}_g${EL_GAIN}_eutropia.conf
sed -e "s|@IN@|$IN|" -e "s|@OUT@|$OUT.part|" -e "s|@DETECTOR_DB@|$DB|" config/eutropia.conf.template > "$CONF"
echo "eutropia $DET: $(ls $IN | wc -l) input files -> $OUT"
city eutropia "$CONF" && mv "$OUT.part" "$OUT" && ls -la "$OUT"
