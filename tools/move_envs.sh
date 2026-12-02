#!/bin/bash
# Recreate the two IC environments on /scratch (home hit its file limit). Home copies are NOT deleted here.
set -eo pipefail
MM=$HOME/bin/micromamba; export MAMBA_ROOT_PREFIX=/scratch/marian/micromamba
E=/scratch/marian/envs; mkdir -p $E
OLD38=$HOME/miniconda/envs/IC-3.8-2024-06-08
# 1. IC-3.8: exact copy from the explicit package list (no solving)
if [ ! -d $E/IC-3.8-2024-06-08 ]; then
  $HOME/miniconda/bin/conda list -p $OLD38 --explicit --md5 > $E/IC-3.8-2024-06-08.explicit.txt
  $OLD38/bin/pip list --format=freeze > $E/IC-3.8-2024-06-08.pip.txt
  $MM create -y -q -p $E/IC-3.8-2024-06-08 -f $E/IC-3.8-2024-06-08.explicit.txt
fi
# pip-only packages (in pip freeze but not in the conda list), except IC itself (used from the source tree)
comm -23 <(cut -d= -f1 $E/IC-3.8-2024-06-08.pip.txt | tr 'A-Z_' 'a-z-' | sort -u) \
         <(grep -v '^#\|^@' $E/IC-3.8-2024-06-08.explicit.txt | sed 's|.*/||; s|-[0-9][^-]*-[^-]*\.\(tar\.bz2\|conda\).*||' | tr 'A-Z_' 'a-z-' | sort -u) \
  | grep -v '^invisible-cities$' > $E/pip_only.txt || true
echo "pip-only packages in IC-3.8: $(tr '\n' ' ' < $E/pip_only.txt)"
for p in $(cat $E/pip_only.txt); do v=$(grep -i "^$p==" $E/IC-3.8-2024-06-08.pip.txt | head -1); [ -n "$v" ] && $E/IC-3.8-2024-06-08/bin/pip install -q --no-deps "$v" || echo "  could not pin $p"; done
# 2. IC-3.13 from upstream's yml, then build upstream IC in it
cd /scratch/marian/IC_ANALYSIS/external/IC_master
[ -d $E/IC-3.13-2026-05-21 ] || $MM create -y -q -p $E/IC-3.13-2026-05-21 -f environment-IC-3.13-2026-05-21.yml
$E/IC-3.13-2026-05-21/bin/pip install -q -e . > /tmp/icm_pip.log 2>&1 || { tail -5 /tmp/icm_pip.log; exit 1; }
# 3. tests
cd /scratch/marian/IC_ANALYSIS
PYTHONPATH=$PWD:$PWD/external/IC:$PWD/external/python_cluster/s2simulation/modules ICDIR=$PWD/external/IC/invisible_cities \
  $E/IC-3.8-2024-06-08/bin/python -c "import sys; from invisible_cities.detsim.light_tables_c import LT_FIBERS; import invisible_cities.cities.detsim, invisible_cities.cities.hypathia, invisible_cities.cities.dorothea; from invisible_cities.database.load_db import DataSiPM; from icana import qbb, paths; print('IC-3.8 on /scratch: fork OK, python', sys.version.split()[0], ', next100fibers SiPMs', len(DataSiPM('next100fibers', 0)))"
PYTHONPATH=$PWD:$PWD/external/IC_master ICDIR=$PWD/external/IC_master/invisible_cities \
  $E/IC-3.13-2026-05-21/bin/python -c "import sys, invisible_cities.cities.zemrude, invisible_cities.cities.sophronia; from icana import paths, fits; print('IC-3.13 on /scratch: upstream OK, python', sys.version.split()[0])"
du -sh $E/* /scratch/marian/micromamba 2>/dev/null
