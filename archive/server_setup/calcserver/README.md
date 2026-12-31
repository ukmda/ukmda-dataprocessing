# Building a new Calcserver

## Create a new AWS asset

* The server is built form Terraform, so clone `calcserver.tf` in the `terraform` folder.
* Update the server AMI, instance type, name etc as desired
* Run `terraform plan` and then `terraform apply`

## Create required folder structure

Run the following

``` bash
mkdir -p ~/ukmon-shared/matches/RMSCorrelate/
mkdir -p ~/data/distrib/canddbs/
mkdir -p ~/runtime/scripts/
mkdir -p ~/src/
mkdir -p ~/src/setup/
mkdir  ~/.ssh && chmod 0700 ~/.ssh
```

## Install some prerequisites

* Login to the new server and install Miniconda using the defaults
* Install the AWS CLI and run `aws configure`.
* Deploy `.bashrc`, `.bash_aliases` and `.vimrc` from `server_setup/calcserver/` to the calcserver user's homedir.
* Deploy `ssh_config` to `~/.ssh/config`
* Deploy an ssh key with write access to the batch server to `~/.ssh` and name it `ukmonkey.pem`. Make sure it is set with permissions 0600.
* Log out and log in again. Ignore any conda-related and python errors for now.

## Install WMPL from my Repo

``` bash
scp batchserver.ukmeteors.co.uk:prod/utils/updateWmpl.sh ~/src/setup/
cd ~/src
git clone -r https://markmac99/WesternMeteorPyLib.git
~/src/setup/updateWmpl.sh PROD notest
```

This will update WMPL.

## Create a Conda environment for testing

``` bash
conda create -y --n wmpl python=3.11
conda activate wmpl
conda install -y -c conda-forge "numpy<2.0" scipy matplotlib cython pytz pyqt pandas
conda install -y -c conda-forge jplephem ephem
conda install -y -c conda-forge watchdog h5py
conda install -y -c conda-forge numba
conda install -y -c conda-forge basemap basemap-data-hires
conda install -y -c conda-forge cartopy paramiko
pip install "pymsis>=0.13"
```

## Create a Python virtualenv for Production runs

The python virtualenv is used to run the calculation process.
Create it, activate it and install the requirements:

``` bash
python -m venv ~/venvs/wmpl
source /home/ubuntu/venvs/wmpl/bin/activate
pip install -r ~/src/WesternMeteorPyLib/requirements.txt
pip install scp pymysql
```

## Copy the data files from the old server

Copy the contents of `~/src/WesternMeteorPyLib/wmpl/share/` from the old server to the same location on the new server.

## Test the installation

Logout and back in then run

``` bash
python -c "from wmpl.Utils.TrajConversions import jd2Date;print(jd2Date(2461180.5))"
```

this should print `(2026, 5, 20, 0, 0, 0, 0.0)`

## Cutting Over

When you're ready to cut over:

* update the terraform file `ssm_variables.tf` to reflect the new values of calcinstance, calcuser and calcserverip.
* These variables are used at runtime by the batch to start, stop and connect with the calc engine.
* Redeploy the terraform with `terraform plan` and `terraform apply`
* On the production batch server, run `$SRC/utils/makeConfig.sh`  to update the configuration file.
