#!/bin/bash
# Copyright (C) 2018-2023 Mark McIntyre
# Create the archive website homepage, and the table and bar chart that appear on the page. 
# Also creates the coverage map, and copies the logfile to the site. 
#
# Parameters
#   none
# 
# Consumes
#   the single station and matched station data files in $DATADIR/single and $DATADIR/matched
#   the most recent match run logfile
#   information about the number of active cameras 
#
# Produces
#   a webpage showing the current summary  - the site homepage
#   the annual barchart of matches
#   a copy of the matching run logfile
#

here="$( cd "$(dirname "$0")" >/dev/null 2>&1 ; pwd -P )"

source $here/../config.ini >/dev/null 2>&1
conda activate $HOME/miniconda3/envs/${WMPL_ENV}
$SRC/utils/clearCaches.sh

logger -s -t $(basename $0 .sh) "starting"
cd $DATADIR

yr=$(date +%Y)

python -c "from reports.createSummaryTable import createSummaryTable; createSummaryTable(curryr='$yr');"

logger -s -t $(basename $0 .sh) "create a coverage map from the kmls"
# make sure correct version of GEOS and PROJ4 available for mapping routines

#LD_LIBRARY_PATH=$LD_LIBRARY_PATH:/usr/local/geos/lib:/usr/local/proj4/lib
#export LD_LIBRARY_PATH
mkdir -p $DATADIR/kmls
mkdir -p $DATADIR/reports/${yr}/coverage

aws s3 sync $WEBSITEBUCKET/img/kmls/ $DATADIR/kmls --quiet 
export KMLTEMPLATE="*25km.kml"
python -m reports.makeCoverageMap $DATADIR/kmls $DATADIR/reports/${yr}/coverage
export KMLTEMPLATE="*70km.kml"
python -m reports.makeCoverageMap $DATADIR/kmls $DATADIR/reports/${yr}/coverage
export KMLTEMPLATE="*100km.kml"
python -m reports.makeCoverageMap $DATADIR/kmls $DATADIR/reports/${yr}/coverage

python -c "from reports.makeCoverageMap import createCoveragePage as ccp ; ccp('reports/${yr}/coverage') ;"

# fix KMLs with incomplete polygons, required to plot with geoJSON
python -c "from utils.kmlHandlers import fixKmls;fixKmls('$DATADIR/kmls');"
aws s3 sync $DATADIR/kmls $WEBSITEBUCKET/img/kmls/  --quiet 
aws s3 sync $DATADIR/kmls $UKMONSHAREDBUCKET/kmls/  --quiet 

logger -s -t $(basename $0 .sh) "create year-to-date barchart"
python -c "from reports.createAnnualBarChart import createBarChart; createBarChart('${DATADIR}','${yr}')"

# update index page
numcams=$(cat $DATADIR/consolidated/activecamcount.txt)
cat $TEMPLATES/frontpage.html | sed "s/#NUMCAMS#/$numcams/g" > $DATADIR/reports/${yr}/newindex.html

logger -s -t $(basename $0 .sh) "copying to website"
aws s3 sync $DATADIR/reports/${yr}/coverage/ $WEBSITEBUCKET/latest/ --exclude "*" --include "coverage*.html" --quiet

aws s3 cp $DATADIR/reports/${yr}/Annual-${yr}.jpg $WEBSITEBUCKET/YearToDate.jpg --quiet

aws s3 cp $DATADIR/reports/${yr}/newindex.html $WEBSITEBUCKET/index.html --quiet
aws s3 cp $DATADIR/reports/${yr}/summarytable.js  $WEBSITEBUCKET/data/ --quiet
aws s3 cp $SRC/website/templates/header.html $WEBSITEBUCKET/templates/ --quiet
aws s3 cp $SRC/website/templates/footer.html $WEBSITEBUCKET/templates/ --quiet

logger -s -t $(basename $0 .sh) "finished"