#!/bin/bash
set -eo pipefail
E=/scratch/marian/envs; MM=$HOME/bin/micromamba; export MAMBA_ROOT_PREFIX=/scratch/marian/micromamba
$E/IC-3.8-2024-06-08/bin/pip install -q --no-deps itsdangerous==2.2.0 peewee==3.18.1 Pint==0.21.1 pytest-instafail==0.4.2 sqlite-web==0.6.4 Werkzeug==3.0.6
diff <($HOME/miniconda/envs/IC-3.8-2024-06-08/bin/pip list --format=freeze 2>/dev/null | grep -v invisible | sort) <($E/IC-3.8-2024-06-08/bin/pip list --format=freeze 2>/dev/null | sort) && echo "IC-3.8 on /scratch: same packages as in home"
cd /scratch/marian/IC_ANALYSIS/external/IC_master
if [ ! -d $E/IC-3.13-2026-05-21 ]; then $MM create -y -p $E/IC-3.13-2026-05-21 -f environment-IC-3.13-2026-05-21.yml 2>&1 | tail -3; fi
$E/IC-3.13-2026-05-21/bin/pip install -q -e . 2>&1 | tail -3
cd /scratch/marian/IC_ANALYSIS
PYTHONPATH=$PWD:$PWD/external/IC:$PWD/external/python_cluster/s2simulation/modules ICDIR=$PWD/external/IC/invisible_cities \
  $E/IC-3.8-2024-06-08/bin/python -c "import sys; from invisible_cities.detsim.light_tables_c import LT_FIBERS; import invisible_cities.cities.detsim, invisible_cities.cities.hypathia, invisible_cities.cities.dorothea; from invisible_cities.database.load_db import DataSiPM; from icana import qbb, paths; print('IC-3.8 /scratch: fork OK, python', sys.version.split()[0], ', next100fibers SiPMs', len(DataSiPM('next100fibers', 0)))"
PYTHONPATH=$PWD:$PWD/external/IC_master ICDIR=$PWD/external/IC_master/invisible_cities \
  $E/IC-3.13-2026-05-21/bin/python -c "import sys, invisible_cities.cities.zemrude, invisible_cities.cities.sophronia; from icana import paths, fits; print('IC-3.13 /scratch: upstream OK, python', sys.version.split()[0])"
du -sh $E/IC-* /scratch/marian/micromamba 2>/dev/null
