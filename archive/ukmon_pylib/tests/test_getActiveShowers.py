# copyright Mark McIntyre, 2027-

# tests for getActiveShowers

import os
import datetime

from utils.getActiveShowers import getActiveShowers, getShowerDets, getShowerPeak, getAltShwrName
from utils.getActiveShowers import getShowerStartEnd, getAltShwrPeak

here = os.path.split(os.path.abspath(__file__))[0]
datadir = os.getenv('TMP', default='/tmp')


def test_getActiveShowers():
    res = getActiveShowers('20260512', aslist=True)
    assert res == ['ETA']

def test_getActiveShowersWithMinors():
    res = getActiveShowers('20261213', aslist=True, inclMinor=True)
    assert res == ['STA', 'GEM', 'LEO', 'HYD', 'NTA', 'MON', 'COM', 'NOO']

def test_getActiveShowersWithMinorsAndSpo():
    res = getActiveShowers('20261213', aslist=True, inclMinor=True, inclSpo=True)
    assert res == ['STA', 'GEM', 'LEO', 'HYD', 'NTA', 'MON', 'COM', 'NOO', 'spo']

def test_getActiveShowersShowall():
    res = getActiveShowers('20261213', showall=True, aslist=True)
    assert res == ['STA', 'GEM', 'LEO', 'HYD', 'NTA', 'MON', 'COM', 'NOO', 'ORN', 'ORS',
     'MVE', 'DAD', 'XVI', 'DKD', 'PSU', 'TPY', 'ACA', 'DSV', 'ASX', 'DGE', 'DRV', 'EHY',
      'TUM', 'FLE', 'EVE', 'DBC', 'NAC', 'LAV', 'DUM', 'DPU', 'M23Y1', 'M25Y1', 'M26Y8', 
      'SGD', 'M26Y30', 'AHY', 'DAB']

def test_getActiveShowersShowallInclSpo():
    res = getActiveShowers('20261213', showall=True, inclSpo=True, aslist=True)
    assert res == ['STA', 'GEM', 'LEO', 'HYD', 'NTA', 'MON', 'COM', 'NOO', 'ORN', 'ORS',
     'MVE', 'DAD', 'XVI', 'DKD', 'PSU', 'TPY', 'ACA', 'DSV', 'ASX', 'DGE', 'DRV', 'EHY',
      'TUM', 'FLE', 'EVE', 'DBC', 'NAC', 'LAV', 'DUM', 'DPU', 'M23Y1', 'M25Y1', 'M26Y8', 
      'SGD', 'M26Y30', 'AHY', 'DAB', 'spo']
