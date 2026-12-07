# Shared by submit.sh and slurm/run_city.slurm: where each step reads and writes.
# Usage: source pipeline.sh; ica_setup <city> <fibers|pmts> <sample>
source "$ICA_ROOT/samples.sh"
# Layout (same on /scratch = $ICA_OUT and /data = $ICA_STORE): <city>/<det>/g<EL_GAIN>/<sample>_<i>[_<c>].<city>.h5
# Input of the previous step: /data if that sample is stored there (tools/store.sh), otherwise /scratch.
ica_root () { compgen -G "$ICA_STORE/$1/$DET/g$EL_GAIN/${SAMPLE}_*.$1.h5" >/dev/null && echo "$ICA_STORE" || echo "$ICA_OUT"; }
ica_setup () {
  CITY=$1; DET=$2; SAMPLE=$3
  [[ -v SAMPLES[$SAMPLE] ]] || { echo "unknown sample $SAMPLE (see samples.sh)"; return 1; }
  read SUB FIRST LAST <<< "${SAMPLES[$SAMPLE]}"
  case $DET in
    fibers) DB=next100fibers; S2=$S2_TABLE_FIBERS ;;
    pmts)   DB=next100;       S2='$ICDIR/database/test_data/NEXT100_S2_LT.h5' ;;
    *) echo "detector must be fibers or pmts"; return 1;;
  esac
  # ICAROS map (notebook 08) of the Kr run at the same gain: used by sophronia and esmeralda.
  KR_SAMPLE=${ICA_KR_SAMPLE:-20250626_Next100_50Kev_ELoff_Kr}
  MAP="$ICA_OUT/icaros/$DET/g$EL_GAIN/$KR_SAMPLE.map.h5"
  [ -f "$ICA_STORE/icaros/$DET/g$EL_GAIN/$KR_SAMPLE.map.h5" ] && MAP="$ICA_STORE/icaros/$DET/g$EL_GAIN/$KR_SAMPLE.map.h5"
  # PSF (eutropia, from the Kr hits of sophronia_psf), used by beersheba.
  PSF="$ICA_OUT/eutropia/$DET/g$EL_GAIN/$KR_SAMPLE.eutropia.h5"
  [ -f "$ICA_STORE/eutropia/$DET/g$EL_GAIN/$KR_SAMPLE.eutropia.h5" ] && PSF="$ICA_STORE/eutropia/$DET/g$EL_GAIN/$KR_SAMPLE.eutropia.h5"
  # 3D Kr map (zemrude_n100, tools/zemrude.sh) used by sophronia_n100.
  MAP3D="$ICA_OUT/zemrude_n100/$DET/g$EL_GAIN/$KR_SAMPLE.map3d.h5"
  [ -f "$ICA_STORE/zemrude_n100/$DET/g$EL_GAIN/$KR_SAMPLE.map3d.h5" ] && MAP3D="$ICA_STORE/zemrude_n100/$DET/g$EL_GAIN/$KR_SAMPLE.map3d.h5"
  # sophronia_n100med: same as sophronia_n100 but with the median 3D map (zemrude fit_function = median, 2026-12-04)
  if [ "$CITY" = sophronia_n100med ]; then
    MAP3D="$ICA_OUT/zemrude_n100/$DET/g$EL_GAIN/$KR_SAMPLE.map3d_med.h5"
    [ -f "$ICA_STORE/zemrude_n100/$DET/g$EL_GAIN/$KR_SAMPLE.map3d_med.h5" ] && MAP3D="$ICA_STORE/zemrude_n100/$DET/g$EL_GAIN/$KR_SAMPLE.map3d_med.h5"
  fi
  IC_CITY=${CITY%_psf}; IC_CITY=${IC_CITY%_n100med}; IC_CITY=${IC_CITY%_n100}   # sophronia_psf, dorothea_n100... run the IC city before the suffix
  [[ $CITY == *_n100* ]] && source "$ICA_ROOT/env_master.sh"   # *_n100*: upstream IC, NEXT-100 settings
  case $CITY in
    detsim)   IN_PATTERN="$NEXUS_DIR/$SUB/${SAMPLE}_@I@.next.h5" ;;
    hypathia) IN_PATTERN="$(ica_root detsim)/detsim/$DET/g$EL_GAIN/${SAMPLE}_@I@.detsim.h5" ;;
    dorothea) IN_PATTERN="$(ica_root hypathia)/hypathia/$DET/g$EL_GAIN/${SAMPLE}_@I@.hypathia.h5" ;;
    sophronia) IN_PATTERN="$(ica_root hypathia)/hypathia/$DET/g$EL_GAIN/${SAMPLE}_@I@.hypathia.h5" ;;
    esmeralda) IN_PATTERN="$(ica_root sophronia)/sophronia/$DET/g$EL_GAIN/${SAMPLE}_@I@.sophronia.h5" ;;
    beersheba) IN_PATTERN="$(ica_root sophronia)/sophronia/$DET/g$EL_GAIN/${SAMPLE}_@I@.sophronia.h5" ;;
    sophronia_psf) IN_PATTERN="$(ica_root hypathia)/hypathia/$DET/g$EL_GAIN/${SAMPLE}_@I@.hypathia.h5" ;;
    dorothea_n100) IN_PATTERN="$(ica_root hypathia)/hypathia/$DET/g$EL_GAIN/${SAMPLE}_@I@.hypathia.h5" ;;
    sophronia_n100|sophronia_n100med) IN_PATTERN="$(ica_root hypathia)/hypathia/$DET/g$EL_GAIN/${SAMPLE}_@I@.hypathia.h5" ;;
    *) echo "city must be detsim, hypathia, dorothea, sophronia, esmeralda, beersheba, sophronia_psf, dorothea_n100, sophronia_n100 or sophronia_n100med"; return 1;;
  esac
  OUT_DIR="$ICA_OUT/$CITY/$DET/g$EL_GAIN"
  OUT_PATTERN="$OUT_DIR/${SAMPLE}_@I@.$CITY.h5"
}
