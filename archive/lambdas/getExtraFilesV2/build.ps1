# build script for the docker image
# Copyright (C) 2018-2023 Mark McIntyre

$loc = get-location
set-location $psscriptroot

$yn=read-host -prompt "update WMPL?"
if ($yn.tolower() -eq "y")
{
    pushd pythoncode
    #ssh ukmbatch "cd ~/src/wmpldev && git stash && git checkout master && git pull"
    ssh ukmbatch "cd ~/src/wmpldev && find . -type d -name __pycache__ -exec rm -Rf {} \;"
    ssh ukmbatch "cd ~/src/wmpldev/wmpl/share && wget -N https://naif.jpl.nasa.gov/pub/naif/generic_kernels/spk/planets/de430.bsp"
    bash -c 'rsync -avz ukmbatch:src/wmpldev/* ./WesternMeteorPyLib/ --exclude "build/" --exclude "*.egg*" --exclude "dist/" --exclude ".git/" '
    pushd WesternMeteorPyLib
    conda activate wmpl
    # force recreation of npy versions of shower tables
    remove-item wmpl/share/*.npy
    python -c "from wmpl.Utils.ShowerAssociation import loadGMNShowerTable"
    python ./UpdateOrbitFiles.py
    conda deactivate
    popd
    popd
}

sam build

set-location $loc
