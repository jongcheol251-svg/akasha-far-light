"""실행기를 가짜 서버로 시험한다: python studio/launcher/test.py <실행기의 사본>. 결과 폴더는 사본 옆에 생긴다"""
import http.server,io,json,zipfile,hashlib,sys,threading,os,subprocess,shutil,time
def pack(names,big=0):
    b=io.BytesIO(); z=zipfile.ZipFile(b,'w')
    for n in names: z.writestr(n,'게임 '+n)
    if big: z.writestr('AKASHA-x/data.bin',os.urandom(big))
    z.close(); return b.getvalue()
ZIP={12:pack(['AKASHA-12/AKASHA.exe','AKASHA-12/AKASHA.pck'],3000000),11:pack(['AKASHA-11/AKASHA.exe']),13:pack(['AKASHA-13/AKASHA.exe'],2000000),14:pack(['../../나쁨.txt','AKASHA-14/AKASHA.exe'])}
state={'mode':'','top':11,'cut':0,'ranges':[]}
class H(http.server.BaseHTTPRequestHandler):
    def log_message(s,*a): pass
    def do_GET(s):
        host='http://127.0.0.1:%d'%s.server.server_address[1]; p=s.path.split('?')[0]
        if p=='/releases':
            if state['mode'] in('403','down'): s.send_response(403); s.end_headers(); return
            out=[]
            for n in sorted(ZIP):
                if n>state['top']: continue
                sha=hashlib.sha256(ZIP[n]).hexdigest()
                if state['mode']=='bad' and n==state['top']: sha='0'*64
                out.append(dict(tag_name='playtest-%d'%n,name='AKASHA',body='- 바뀐 점',draft=False,published_at='2026-12-30T00:00:00Z',assets=[dict(name='AKASHA-playtest-%d-debug.zip'%n,size=len(ZIP[n]),digest='sha256:'+sha,browser_download_url=host+'/releases/download/playtest-%d/AKASHA-playtest-%d-debug.zip'%(n,n))]+([dict(name='AKASHA-Launcher.exe',size=len(NEW),digest='sha256:'+hashlib.sha256(NEW).hexdigest(),browser_download_url=host+'/self')] if state['mode']=='self' else [])))
            b=json.dumps(out).encode(); s.send_response(200); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b); return
        if p=='/releases/latest':
            if state['mode']=='down': s.send_response(500); s.end_headers(); return
            s.send_response(302); s.send_header('Location',host+'/releases/tag/playtest-%d'%state['top']); s.end_headers(); return
        b=NEW if p=='/self' else ZIP[int(p.split('playtest-')[1].split('/')[0])]; a=0; r=s.headers.get('Range')
        state['ranges'].append(r)
        if r: a=int(r[6:].split('-')[0]); s.send_response(206); s.send_header('Content-Range','bytes %d-%d/%d'%(a,len(b)-1,len(b)))
        else: s.send_response(200)
        s.send_header('Content-Length',str(len(b)-a)); s.end_headers()
        if state['cut']: s.wfile.write(b[a:a+state['cut']]); state['cut']=0; s.wfile.flush(); s.connection.close(); return
        s.wfile.write(b[a:])
srv=http.server.ThreadingHTTPServer(('127.0.0.1',0),H); threading.Thread(target=srv.serve_forever,daemon=True).start()
exe=sys.argv[1]; NEW=open(exe,'rb').read()+b'new'; home=os.path.join(os.path.dirname(exe),'home%d'%int(time.time()))
def go(title,want,extra=[],**k):
    state.update(dict(mode='',cut=0)); state.update(k); state['ranges']=[]
    c=subprocess.run([exe]+extra+['-home',home,'-source','http://127.0.0.1:%d'%srv.server_address[1],'-auto'],timeout=40).returncode
    log=open(home+'/auto.log',encoding='utf-8').read().replace('\n',' / ')
    ok=all(w in log for w in want); print('%s %s: %d %s %s | %s'%('통과' if ok else '**실패**',title,c,log,state['ranges'],sorted(os.listdir(home))))
go('처음 받기',["준비된 판 'playtest-11'"],top=11)
go('이미 새 판',["받은 판 'playtest-11'","준비된 판 'playtest-11'"],top=11)
go('받다가 끊김',["실패"],top=12,cut=900000)
go('이어 받기',["준비된 판 'playtest-12'"],top=12)
go('목록이 막힘',["준비된 판 'playtest-13'"],top=13,mode='403')
go('깨진 파일',["실패 InvalidData","온전하지"],top=14,mode='bad')
go('이상한 압축',["실패 InvalidData","이상합니다"],top=14)
go('인터넷 없음',["끊김 True"],top=13,mode='down')
go('실행기 바꾸기',['실행기 낡음 True','실행기를 바꿈'],extra=['-renew'],top=13,mode='self')
go('바뀐 실행기',['실행기 낡음 False'],top=13,mode='self')
home+='w'; state.update(mode='',top=12)
w=subprocess.Popen([exe,'-home',home,'-source','http://127.0.0.1:%d'%srv.server_address[1],'-go']); time.sleep(6)
print('통과' if w.poll() is None and os.path.exists(home+'/playtest-12') else '**실패**','창을 띄우고 단추로 받기:',sorted(os.listdir(home))); w.kill()
print('새 실행기로 바뀜:',open(exe,'rb').read()==NEW,' 옛것 지움:',not os.path.exists(exe+'.old'))
print('밖에 쓰인 파일:',[f for f in os.listdir(os.path.dirname(exe)) if '나쁨' in f])
