#!/bin/bash
# Copyright (C) 2018-2023 Mark McIntyre

if [[ "$1" != "PROD" && "$1" != "DEV" ]] ; then
    echo "must provide runtime env of PROD or DEV"
    exit -1
fi 
RUNTIME_ENV=$1
envname=$(echo $RUNTIME_ENV | tr '[:upper:]' '[:lower:]')

here="$( cd "$(dirname "$0")" >/dev/null 2>&1 ; pwd -P )"

pushd $here/archive
echo "Updating codebase..."
git pull

echo "Updating code..."
mkdir -p ~/${envname}
[ -d ~/$envname/data ] && msg="upgrade" || msg="install"
for loc in analysis ukmon_pylib website cronjobs utils static_content
do
	rsync -a --delete $loc/ ~/${envname}/$loc
	chmod +x ~/${envname}/$loc/*.sh > /dev/null 2>&1
done
rsync -a share/*.json ~/${envname}/data/share
rsync -a share/*.xlsx ~/${envname}/data/share
rsync -a share/*.md ~/${envname}/data/share

echo "Creating data folders..."
DATADIR=~/$envname/data
mkdir -p $DATADIR/{admin,browse,consolidated,costs,dailyreports,distrib,kmls,manualuploads,share}
mkdir -p $DATADIR/{lastlogs,latest,matched,orbits,reports,searchidx,single,trajdb,videos,shwrinfo}
mkdir -p $DATADIR/browse/{annual,monthly,daily,showers}
mkdir -p ~/$envname/logs
mkdir -p ~/.logrotate
mkdir -p ~/.aws
mkdir -p ~/server_setup

rsync -a --delete shwrinfo/ $DATADIR/shwrinfo

rsync -a server_setup/*.sh ~/server_setup
rsync -a server_setup/*.py ~/server_setup
chmod +x ~/server_setup/*.sh

echo "Checking conda environment..."
if [[ -f ~/.condaon  && -d ~/miniconda3/envs/wmpl ]]
then
    pushd $here
    source ~/.condaon
    conda activate wmpl
    pip install -r archive/ukmon_pylib/additional_requirements.txt | grep -v "already satisfied"
    echo ""
    popd
fi

echo "Updating meteor shower tables..."
# update the IMO and GMN meteor shower tables if missing
if [ ! -f ~/${envname}/data/share/IMO_Working_Meteor_Shower_List.xml ] 
then
    ~/$envname/cronjobs/getImoWSfile.sh
    echo ""
fi 
rsync -a server_setup/batchserver/pytest.ini ~/src/wmpldev
rsync -a server_setup/batchserver/pytest.ini ~/src/WesternMeteorPyLib
echo ""
read -n 1 -p "Update $envname configuration files? (y/N) " yesno 
if [[ "$yesno" == "y"  || "$yesno" == "Y" ]] 
then 
    echo ""
    echo "Updating config for $envname"
    ~/$envname/utils/makeConfig.sh $RUNTIME_ENV
    for fil in .bashrc .bash_aliases .vimrc .condaon 
    do
        rsync -a server_setup/batchserver/$fil ~
    done 
    mkdir -p ~/.logrotate
    rsync -a server_setup/batchserver/logs.conf ~/.logrotate
else
    echo ""
    echo skipping config and bashrc
fi 
echo ""
popd
echo "$msg complete"
