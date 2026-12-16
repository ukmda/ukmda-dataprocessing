# build script for the docker image
# Copyright (C) 2018-2023 Mark McIntyre

$loc = get-location
set-location $psscriptroot

$env=$args[0]
$prof="ukmda_admin"
$imagename="trajsolver${env}"
$accid = (aws sts get-caller-identity --profile $prof | convertfrom-json).account
$region = "eu-west-2"
$registry = "${accid}.dkr.ecr.${region}.amazonaws.com"
$repo = "calcengine/${imagename}"

write-output "building $imagename in $accid"

$yn=read-host -prompt "update WMPL?"
if ($yn.tolower() -eq "y")
{
    ssh ukmbatch "cd ~/src/wmpldev && git stash && git checkout distrib_processing && git pull"
    ssh ukmbatch "cd ~/src/wmpldev && find . -type d -name __pycache__ -exec rm -Rf {} \;"
    bash -c 'rsync -avz ukmbatch:src/wmpldev/* ./WesternMeteorPyLib/ --exclude "build/" --exclude "*.egg*" --exclude "dist/" --exclude ".git/" --exclude "**/*.bsp"  --exclude "wmpl/MetSim" --exclude "wmpl/CAMO" '
    pushd WesternMeteorPyLib
    Remove-Item wmpl/Utils/DynamicMassFit.py
    # force recreation of npy versions of shower tables
    remove-item wmpl/share/*.npy
    conda activate wmpl
    python -c "from wmpl.Utils.ShowerAssociation import loadGMNShowerTable"
    # update cometary and asteroidal orbit tables
    python ./UpdateOrbitFiles.py
    echo "getting DE430 Planetary Ephemerides Kernel"
    curl "https://naif.jpl.nasa.gov/pub/naif/generic_kernels/spk/planets/de430.bsp" -o wmpl/share/de430.bsp
    conda deactivate
    popd
}

if ($env -eq "test") { move-item awskeys.test awskeys}

docker build . -t ${imagename}
if (! $?)
{
    write-output "build failed"
    exit
}
set-location $loc
if ($env -eq "test") { move-item awskeys awskeys.test }

$yn=read-host -prompt "upload to ECR?"
if ($yn.tolower() -eq "y") {
    aws ecr get-login-password --region "$region" --profile $prof | docker login --username AWS --password-stdin "$registry"
    docker tag ${imagename}:latest ${registry}/${repo}:latest
    docker push ${registry}/${repo}:latest
}else {
    write-output "To test the container do docker run -t $imagename 20260416_000"
    Write-Output "where the last arg is a folder in s3://ukmda-shared/test/matches/distrib"
    Write-Output "that contains candidate pickles"
}


set-location $loc
