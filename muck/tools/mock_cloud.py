# stands in for the other end while testing: same answers as cloud.sql
import json,sys,secrets,gzip
from http.server import *
P={};T={};V={}
class H(BaseHTTPRequestHandler):
    def log_message(s,*a): pass
    def hd(s,n=0,z=False):
        s.send_response(200)
        for k in('Origin','Headers','Methods'): s.send_header('Access-Control-Allow-'+k,'*')
        s.send_header('Access-Control-Allow-Headers','content-type,apikey'); s.send_header('Access-Control-Expose-Headers','Content-Encoding'); z and s.send_header('Content-Encoding','gzip'); s.send_header('Content-Type','application/json'); s.send_header('Content-Length',str(n)); s.end_headers()
    def do_OPTIONS(s): s.hd()
    def do_POST(s):
        d=json.loads(s.rfile.read(int(s.headers['Content-Length']))); f=s.path.split('/')[-1]; n=d.get('name','').strip().lower()
        def go():
            if f=='muck_join':
                if len(d['pass'])<6: return {'error':'pass'}
                if n in P: return {'error':'taken'}
                P[n]=(d['name'],d['pass'])
            if f in('muck_join','muck_enter'):
                if P.get(n,(0,0))[1]!=d['pass']: return {'error':'wrong'}
                t=secrets.token_hex(8); T[t]=n; return {'token':t,'name':P[n][0]}
            p=T.get(d['token'])
            if f=='muck_leave': T.pop(d['token'],0); return {}
            if not p: return {'error':'out'}
            if f=='muck_look': return {'saves':{k[1]:{'rev':v[0],'note':v[2],'ago':60} for k,v in V.items() if k[0]==p}}
            k=(p,d['slot']); v=V.get(k,(0,'',''))
            if f=='muck_get': return {'rev':v[0],'body':v[1],'note':v[2]}
            if v[0]!=d['base']: return {'error':'newer'}
            V[k]=(v[0]+1,d['body'],d['note']); print(f,k,len(d['body']),d['note'],flush=True); return {'rev':v[0]+1}
        b=json.dumps(go()).encode(); z=len(b)>40 and 'gzip' in s.headers.get('Accept-Encoding',''); b=gzip.compress(b) if z else b; s.hd(len(b),z); s.wfile.write(b)
ThreadingHTTPServer(('127.0.0.1',int(sys.argv[1])),H).serve_forever()
