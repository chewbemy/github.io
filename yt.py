#!/usr/bin/env python3
# YouTube auto-broadcast for the 24/7 lives (stdlib only).
#   yt.py auth NAME    one-time consent for the channel of /opt/live/NAME.env (device code)
#   yt.py start NAME   before ffmpeg starts: close the old broadcast, make a fresh one bound to the key
#   yt.py check NAME   every 15 min: make a broadcast if the channel has none
import json, sys, time, urllib.request, urllib.parse, urllib.error, datetime, os
D = '/opt/live/yt'
API = 'https://www.googleapis.com/youtube/v3/'
SCOPE = 'https://www.googleapis.com/auth/youtube'

def log(m):
    print(m, flush=True)
    with open(D + '/yt.log', 'a') as f: f.write(time.strftime('%Y-%m-%d %H:%M:%S ') + m + '\n')

def post(url, data):
    r = urllib.request.Request(url, urllib.parse.urlencode(data).encode())
    try:
        return json.load(urllib.request.urlopen(r, timeout=30))
    except urllib.error.HTTPError as e:
        return json.loads(e.read() or b'{}')

def client(): return json.load(open(D + '/client.json'))

def key(name):
    for l in open('/opt/live/%s.env' % name):
        if l.startswith('KEY='): return l.strip()[4:]
        if 'live2/' in l: return l.strip().split('live2/')[1]
    return None

def auth(name):
    c = client()
    r = post('https://oauth2.googleapis.com/device/code', {'client_id': c['id'], 'scope': SCOPE})
    if 'user_code' not in r: print('Errore:', r); return
    print('\n=== %s ===\nApri  %s  e scrivi il codice:  %s\nScegli il canale giusto, poi Avanzate > Vai a Live 24-7 > Consenti.\n' % (name, r['verification_url'], r['user_code']), flush=True)
    end = time.time() + r.get('expires_in', 1800)
    while time.time() < end:
        time.sleep(r.get('interval', 5))
        t = post('https://oauth2.googleapis.com/token', {'client_id': c['id'], 'client_secret': c['secret'],
                 'device_code': r['device_code'], 'grant_type': 'urn:ietf:params:oauth:grant-type:device_code'})
        if 'refresh_token' in t:
            p = '%s/%s.token' % (D, name)
            open(p, 'w').write(t['refresh_token']); os.chmod(p, 0o600)
            ch = api('GET', 'channels?part=snippet&mine=true', tok=t['access_token'])
            title = (ch.get('items') or [{}])[0].get('snippet', {}).get('title', '?')
            print('OK: %s collegato al canale "%s"' % (name, title)); return
        if t.get('error') not in ('authorization_pending', 'slow_down'):
            print('Errore:', t.get('error'), t.get('error_description', '')); return
    print('Codice scaduto, rilancia.')

def token(name):
    c = client()
    rt = open('%s/%s.token' % (D, name)).read().strip()
    t = post('https://oauth2.googleapis.com/token', {'client_id': c['id'], 'client_secret': c['secret'],
             'refresh_token': rt, 'grant_type': 'refresh_token'})
    if 'access_token' not in t: raise Exception('token: %s' % t)
    return t['access_token']

def api(method, path, body=None, tok=None):
    r = urllib.request.Request(API + path, method=method, data=json.dumps(body).encode() if body is not None else (b'' if method == 'POST' else None),
                               headers={'Authorization': 'Bearer ' + tok, 'Content-Type': 'application/json'})
    try:
        return json.loads(urllib.request.urlopen(r, timeout=30).read() or b'{}')
    except urllib.error.HTTPError as e:
        return {'error': json.loads(e.read() or b'{}').get('error', {}).get('message', str(e.code))}

def golive(name, bid, tok):
    tr = lambda st: api('POST', 'liveBroadcasts/transition?broadcastStatus=%s&id=%s&part=status' % (st, bid), tok=tok)
    r = tr('live')
    if 'error' in r:
        tr('testing'); time.sleep(20); r = tr('live')
    log('%s: messa in onda %s: %s' % (name, bid, r.get('error', 'ok')))
    if 'error' in r and not os.path.exists('/run/live-rotating'):
        log('%s: riavvio lo stream per far partire la live' % name)
        import subprocess; subprocess.Popen(['systemctl', 'restart', 'live@' + name])

ACTIVE = ('created', 'ready', 'testStarting', 'testing', 'liveStarting', 'live')

def run(name, mode):
    if not os.path.exists('%s/%s.token' % (D, name)): log('%s: nessun collegamento (token mancante)' % name); return
    if mode == 'start': time.sleep(30)  # let YouTube see the stream stop, so auto-start fires on the new one
    tok = token(name); k = key(name)
    ss = api('GET', 'liveStreams?part=id,cdn,status&mine=true&maxResults=50', tok=tok)
    s = [x for x in ss.get('items', []) if x['cdn'].get('ingestionInfo', {}).get('streamName') == k]
    if not s: log('%s: chiave non trovata tra gli stream del canale %s' % (name, ss.get('error', ''))); return
    sid = s[0]['id']; sstat = s[0]['status'].get('streamStatus')
    bb = api('GET', 'liveBroadcasts?part=id,snippet,status,contentDetails&mine=true&broadcastType=all&maxResults=50', tok=tok).get('items', [])
    mine = [b for b in bb if not b['snippet'].get('isDefaultBroadcast')]
    bound = [b for b in mine if b['contentDetails'].get('boundStreamId') == sid and b['status']['lifeCycleStatus'] in ACTIVE]
    if mode == 'start':
        for b in bound:
            if b['status']['lifeCycleStatus'] in ('live', 'liveStarting', 'testing', 'testStarting'):
                api('POST', 'liveBroadcasts/transition?broadcastStatus=complete&id=%s&part=status' % b['id'], tok=tok)
                log('%s: chiusa la live precedente %s' % (name, b['id']))
            elif not b['contentDetails'].get('enableAutoStart'):
                api('DELETE', 'liveBroadcasts?id=%s' % b['id'], tok=tok)
                log('%s: eliminata live senza avvio automatico %s' % (name, b['id']))
        bound = [b for b in bound if b['status']['lifeCycleStatus'] in ('created', 'ready') and b['contentDetails'].get('enableAutoStart')]
    if bound:
        b = bound[0]
        if mode == 'check' and b['status']['lifeCycleStatus'] == 'ready' and sstat == 'active':
            golive(name, b['id'], tok); return
        log('%s: ok, live %s (%s) "%s" - stream %s' % (name, b['id'], b['status']['lifeCycleStatus'], b['snippet']['title'][:50], sstat)); return
    tpl = sorted(bb, key=lambda b: b['snippet'].get('actualStartTime') or b['snippet'].get('scheduledStartTime') or '', reverse=True)
    sn = tpl[0]['snippet'] if tpl else {'title': name, 'description': ''}
    pv = tpl[0]['status'].get('privacyStatus', 'public') if tpl else 'public'
    now = (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(seconds=30)).strftime('%Y-%m-%dT%H:%M:%SZ')
    nb = api('POST', 'liveBroadcasts?part=snippet,status,contentDetails', {
        'snippet': {'title': sn['title'][:100], 'description': sn.get('description', '')[:5000], 'scheduledStartTime': now},
        'status': {'privacyStatus': pv, 'selfDeclaredMadeForKids': False},
        'contentDetails': {'enableAutoStart': True, 'enableAutoStop': True, 'enableDvr': True,
                           'latencyPreference': 'normal', 'monitorStream': {'enableMonitorStream': False}}}, tok=tok)
    if 'id' not in nb: log('%s: errore creazione: %s' % (name, nb)); return
    api('POST', 'liveBroadcasts/bind?id=%s&part=id,contentDetails&streamId=%s' % (nb['id'], sid), tok=tok)
    log('%s: nuova live %s "%s"' % (name, nb['id'], sn['title'][:60]))
    if mode == 'check' and sstat == 'active':
        time.sleep(15); golive(name, nb['id'], tok)

def test():
    c = client()
    t = post('https://oauth2.googleapis.com/token', {'client_id': c['id'], 'client_secret': c['secret'],
             'refresh_token': 'x', 'grant_type': 'refresh_token'})
    ok = t.get('error') == 'invalid_grant'
    print('Secret giusto' if ok else 'Secret SBAGLIATO (%s)' % t.get('error'))
    sys.exit(0 if ok else 1)

if __name__ == '__main__':
    cmd, names = sys.argv[1], sys.argv[2:]
    if cmd == 'test': test()
    if not names: names = sorted(f[:-6] for f in os.listdir(D) if f.endswith('.token'))
    if not names: print('Nessun canale collegato in', D)
    for n in names:
        try:
            auth(n) if cmd == 'auth' else run(n, cmd)
        except Exception as e:
            log('%s: %s' % (n, e))
