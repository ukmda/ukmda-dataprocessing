# build script for the docker image
# Copyright (C) 2018-2023 Mark McIntyre

$loc = get-location
set-location $psscriptroot

$yn=read-host -prompt "update WMPL?"
if ($yn.tolower() -eq "y")
{
    pushd pythoncode
    #ssh ukmbatch "cd ~/src/wmpldev && git stash && git checkout master && git pull"
    ssh ukmbatch "~/prod/utils/updateWmpl.sh DEV notest"
    bash -c 'rsync -avz ukmbatch:src/wmpldev/* ./WesternMeteorPyLib/ --exclude "build/" --exclude "*.egg*" --exclude "dist/" --exclude ".git/" '
    popd
}

sam build

set-location $loc
