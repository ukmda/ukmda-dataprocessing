#!/bin/bash

# copyright Mark McIntyre, 2026-

# Script to update WMPL on the server

here="$( cd "$(dirname "$0")" >/dev/null 2>&1 ; pwd -P )"
source ~/miniconda3/etc/profile.d/conda.sh
conda activate wmpl

if [[ "$1" != "PROD" && "$1" != "DEV" ]] ; then
    echo "must provide runtime env of PROD or DEV"
    exit -1
fi 
envname=$(echo $1 | tr '[:upper:]' '[:lower:]')

[ "$envname" == "PROD" ] && targdir=$HOME/src/WesternMeteorPyLib || targdir=$HOME/src/wmpldev

export PYTHONPATH=$targdir

pushd $targdir
git fetch 
git pull

# force recreation of npy versions of shower tables
rm -f wmpl/share/*.npy

pushd ./wmpl/share 
wget -N https://naif.jpl.nasa.gov/pub/naif/generic_kernels/spk/planets/de430.bsp
popd 

python -c "from wmpl.Utils.ShowerAssociation import loadGMNShowerTable"
python ./UpdateOrbitFiles.py
find . -type d -name __pycache__ -exec rm -Rf {} \;

ls -ltr ./wmpl/share

if [ "$2" != "notest" ] ; then 
    read -p "Do you want to run tests? (y/n) " yesno

    if [ "$yesno" == 'y' ] ; then 
        # note: ignored tests are enumerated in pytest.ini on the server
        pytest wmpl/Trajectory/Tests 
        pytest wmpl/Utils/Tests 
    fi 
fi
popd

echo "make sure you have updated the containers:"
echo "  trajsolver"
echo ""
echo "And the lambdas:"
echo "  getExtraFilesV2"
echo "  matchpickle"
echo ""
echo "and both the batchserver and calcserver"