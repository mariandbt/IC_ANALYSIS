# Upstream IC (next-exp/IC master, pinned 939200b5) for the *_n100 steps: NEXT-100 reconstruction settings.
# Source after env.sh (keeps the data paths). Env created with micromamba (tools/install_icmaster.sh).
_ica_u=$-; set +u
source "$HOME/miniconda/etc/profile.d/conda.sh"
conda activate /scratch/marian/envs/IC-3.13-2026-05-21   # on /scratch (home file limit)
[[ $_ica_u == *u* ]] && set -u; unset _ica_u
export ICTDIR="$ICA_ROOT/external/IC_master"
export ICDIR="$ICTDIR/invisible_cities"
export PATH="$ICTDIR/bin:$PATH"
export PYTHONPATH="$ICA_ROOT:$ICTDIR"
echo "IC_ANALYSIS: upstream IC from $ICTDIR ($(git -C "$ICTDIR" rev-parse --short HEAD)), env IC-3.13-2026-05-21"
