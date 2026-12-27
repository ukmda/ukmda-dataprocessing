# Copyright (C) 2018-2023 Mark McIntyre
# 
# python code behind the MatchData API
# 

import os
import boto3
import json
import pymysql.cursors
import math


def fileToJsonString(flis):
    hdr = ['No','statid','ign','t','jd','m1','m2','az','alt','azl','altl','rao', 
           'deco','ral','decl','X','Y','Z','lat','lon','H','range','length','svd',
           'lag','vel','pvel', 'hres','vres','ares','vmag','amag']
    ptsarray='['
    gotpts = False
    for fli in flis:
        if fli[:6] == 'Points':
            gotpts = True
            continue
        elif fli[:6] == '------' or fli[:4] == ' No,':
            continue
        elif gotpts is True and (len(fli) < 2 or 'Notes' in fli):
            gotpts=False
            break
        elif gotpts is True:
            spls = fli.split(',')
            thisrow = '{'
            for h, s in zip(hdr, spls):
                thisrow = thisrow + f'"{h}": "{s.strip()}",'
            thisrow = thisrow[:-1] + '},'
            ptsarray = ptsarray + thisrow
    ptsarray = ptsarray[:-1] + ']'
    ptsarray = '{' + f'"points": {ptsarray}' + '}'
    return ptsarray


def getSqlLoginDetails():
    # retrieve password and host from SSM. This allows me to manage them from Terraform
    ssm = boto3.client('ssm', region_name='eu-west-1')
    res = ssm.get_parameter(Name='prod_dbpw', WithDecryption=True)
    password = res['Parameter']['Value']
    res = ssm.get_parameter(Name='prod_dbhost')
    host = res['Parameter']['Value'] 
    # should really do these too but they won't change often if at all
    user = 'batch'
    db = 'ukmon'
    return host, user, password, db


def periodToSqlFragment(period):
    if period == 'am':
        frag = "and s._h_ut < 12"
    elif period == 'pm':
        frag = "and s._h_ut >= 12"
    elif '-' in period:
        sh,eh = period.split('-')
        frag = f"and s._h_ut >={sh} and s._h_ut < {eh}"
    return frag


def checkRange(event, lat2, lon2, range):
    # try/except block to catch bad data
    try:
        if '_lat1' in event:
            lat1 = (float(event['_lat1']) + float(event['_lat2']))/2
            lon1 = (float(event['_lng1']) + float(event['_lng2']))/2
        else:
            lat1 = float(event['lat'])
            lon1 = float(event['lng'])
        dlat = math.radians(lat2 - lat1)
        dlon = math.radians(lon2 - lon1)
        lat1 = math.radians(lat1)
        lon1 = math.radians(lon1)
        lat2 = math.radians(lat2)
    except Exception:
        return True
    a = math.sin(dlat/2) * math.sin(dlat/2) + math.cos(lat1) \
        * math.cos(lat2) * math.sin(dlon/2) * math.sin(dlon/2)
    c = 2 * math.atan2(math.sqrt(a), math.sqrt(1-a))
    radius = 6371 # km
    d = radius * c
    if d < range:
         return True
    return False


def getMatchData(statid, dtstr, period=None, lat=None, lon=None, range=None):
    """
    Get a list of matches 
    parameters:
    station     station id to use, None for all stations
    dtstr       date fragment eg 20261222
    period      optional period of the day eg '0-6' 'am', 'pm;
    lat         optional observer latitude
    lon         optional observer longitude
    range       optional distance from observer
    """

    host, user, passwd, db = getSqlLoginDetails()
    connection = pymysql.connect(host=host, user=user, password=passwd, database=db, cursorclass=pymysql.cursors.DictCursor)  
    try:
        statfrag = f"and s.stations like '%{statid}%' " if statid is not None else ""
        perfrag = periodToSqlFragment(period) if period is not None else ""
        with connection.cursor() as cursor:
            sql = f"SELECT s.orbname, (s._lat2+s._lat1)/2 as lat, (s._lng2+s._lng1)/2 as lng from matches s where s.orbname like '{dtstr}%' {statfrag} {perfrag} and status=1"
            cursor.execute(sql)
            result = cursor.fetchall()
    finally:
        connection.close()
    res=''
    checkrange = False if lat is None or lon is None or range is None else True
    for event in result:
        if not checkrange:
            res = res + '{"orbname": "' +  event['orbname'] + '"}\n'
        elif checkRange(event, lat, lon, range):
            res = res + '{"orbname": "' +  event['orbname'] + '"}\n'
    return res


def getSummaryData(dtstr, period=None, lat=None, lon=None, range=None):
    """
    Get a a list of properties for a set of trajectories
    parameters:
    dtstr       date fragment eg 20261222
    period      optional period of the day eg '0-6' 'am', 'pm;
    lat         optional observer latitude
    lon         optional observer longitude
    range       optional distance from observer
    """
    
    host, user, passwd, db = getSqlLoginDetails()
    perfrag = periodToSqlFragment(period) if period is not None else ""
    connection = pymysql.connect(host=host, user=user, password=passwd, database=db, cursorclass=pymysql.cursors.DictCursor)  
    fieldlist = '_localtime,_mjd,_sol,_ID1,_amag,_ra_o,_dc_o,_ra_t,_dc_t,_elng,_elat,_vo,_vi,_vg,_vs,_a,_q,_e,_p,_peri,_node,_incl,'\
        '_stream,_mag,_dur,_lng1,_lat1,_H1,_lng2,_lat2,_H2,_LD21,_az1r,_ev1r,_Nts,_Nos,_leap,_tme,_dt,'\
        'dtstamp,orbname,iau,shwrname as name,mass,pi,Q,true_anom,EA,MA,Tj,T,last_peri,jacchia1,Jacchia2,numstats,stations'
    expr = f"SELECT {fieldlist} from matches s where s.orbname like '{dtstr}%' {perfrag} and status=1"
    result=[]
    try:
        with connection.cursor() as cursor:
            cursor.execute(expr)
            result = cursor.fetchall()
    finally:
        connection.close()
    checkrange = False if lat is None or lon is None or range is None else True
    if len(result) > 0:
        if not checkrange:
            res = json.dumps(result)
        else:
            filtered_res = []
            # go through the array removing rows that are too far from the observer
            for event in result:
                if checkRange(event, lat, lon, range):
                    filtered_res.append(event)
            res = json.dumps(filtered_res)
    else:
        res=json.dumps({'result': 'no data'})
    res = res.replace('}, {','},\n{')
    return res


def getDetailData(orbname):
    """
    Get detail of a specific trajectory by name
    """
    host, user, passwd, db = getSqlLoginDetails()
    connection = pymysql.connect(host=host, user=user, password=passwd, db=db, cursorclass=pymysql.cursors.DictCursor)  
    expr = f"SELECT * from matches s where s.orbname like '{orbname}%'"
    try:
        with connection.cursor() as cursor:
            cursor.execute(expr)
            result = cursor.fetchall()
    finally:
        connection.close()
    if len(result) > 0:
        res = json.dumps(result[0])
    else: 
        res=json.dumps({'result': 'no data'})
    res = res.replace('}, {','},\n{')
    return res


def lambda_handler(event, context):
    webbuck = os.getenv('WEBBUCKET', default='ukmda-website')
    #print('received event', json.dumps(event))
    qs = event['queryStringParameters']
    if qs is None:
        return {
            'statusCode': 200,
            'body': 'usage: detections?reqtyp=xxx&reqval=yyyy[&points=1][&period=am|pm|h-h]'
        }
    reqtyp = qs['reqtyp']
    points = True if 'points' in qs else False
    range = float(qs['range']) if 'range' in qs else None
    lat = float(qs['lat']) if 'lat' in qs else None
    lon = float(qs['lon']) if 'lon' in qs else None

    if reqtyp == 'station':
        statid = qs['statid']
        dtstr = qs['reqval']
        print(f'station data requested for {statid} on {dtstr}')
        res = getMatchData(statid, dtstr, lat, lon, range)
    elif reqtyp == 'summary':
        dtstr = qs['reqval']
        period = qs['period'] if 'period' in qs else None
        print(f'summary data requested for {dtstr}')
        res = getSummaryData(dtstr, period, lat, lon, range)
    elif reqtyp == 'matches':
        dtstr = qs['reqval']
        period = qs['period'] if 'period' in qs else None
        print(f'match data requested for {dtstr}')
        res = getMatchData(None, dtstr, period, lat, lon, range)
    elif reqtyp == 'detail':
        orbname = qs['reqval']
        print(f'detail requested for {orbname}')
        res = getDetailData(orbname)
        if points:
            print(f'points requested for {orbname}')
            if 'imgstr' in res:
                url = json.loads(res)['imgstr']
                url = url.replace('ground_track.png','report.txt')
                reppth = url.split('//', 1)[1].split('/',1)[1]
                _, repname = os.path.split(reppth)
                try:
                    tmpfname = f'/tmp/{repname}'
                    s3 = boto3.client('s3')
                    s3.download_file(webbuck, reppth, tmpfname)
                    flis = open(tmpfname, 'r').readlines()
                    os.remove(tmpfname)
                    res = fileToJsonString(flis)
                except Exception:
                    print('report file unavailable')
                    res = '{"points": "unavailable"}'
            else:
                res = '{"points": "unavailable"}'

    else:
        res = '{"invalid request type - must be one of \'matches\', \'detail\', \'station\',\'summary\'"}'
    
    print(res)
    return {
        'statusCode': 200,
        'body': res
    }
