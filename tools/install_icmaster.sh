#!/bin/bash
# Create the IC master env with micromamba (conda 4.9.2's solver runs out of memory), then build IC.
set -eo pipefail
mkdir -p "$HOME/bin"
if [ ! -x "$HOME/bin/micromamba" ]; then
  curl -Ls https://micro.mamba.pm/api/micromamba/linux-64/latest | tar -xj -C /tmp bin/micromamba
  mv /tmp/bin/micromamba "$HOME/bin/micromamba"
fi
"$HOME/bin/micromamba" --version
cd /scratch/marian/IC_ANALYSIS/external/IC_master
ENV=IC-3.13-2026-05-21; PREFIX=$HOME/miniconda/envs/$ENV
[ -d "$PREFIX" ] || MAMBA_ROOT_PREFIX=$HOME/micromamba "$HOME/bin/micromamba" create -y -q -p "$PREFIX" -f environment-$ENV.yml
source "$HOME/miniconda/etc/profile.d/conda.sh"; conda activate "$PREFIX"; python --version
export ICTDIR=$PWD ICDIR=$PWD/invisible_cities/ PYTHONPATH=$PWD
pip3 install -q -e . > /tmp/icmaster_pip.log 2>&1 || { tail -20 /tmp/icmaster_pip.log; exit 1; }
python -c "from invisible_cities.database.load_db import DataSiPM; print('next100 SiPMs:', len(DataSiPM('next100', 0)))"
python -c "import invisible_cities.cities.zemrude, invisible_cities.cities.sophronia; print('zemrude and sophronia import OK')"
