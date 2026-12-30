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

# ---- 설치 위치 바꾸기. 다른 드라이브는 subst로 잠깐 만든 글자를 쓰고 끝나면 없앤다 ----
base=os.path.join(os.path.dirname(exe),'move%d'%int(time.time())); os.makedirs(base+'/run'); os.makedirs(base+'/disk'); config=base+'/config/folder.txt'
mine=base+'/run/Launcher.exe'; open(mine,'wb').write(NEW[:-3]); state.update(mode='',cut=0,top=12)
URL='http://127.0.0.1:%d'%srv.server_address[1]
def run(*a): return subprocess.run([mine,'-config',config,'-source',URL,'-auto']+list(a),timeout=40).returncode
def read(home): return open(home+'/auto.log',encoding='utf-8').read().strip().replace('\n',' / ') if os.path.exists(home+'/auto.log') else '(기록 없음)'
def check(title,ok,more=''): print('%s %s | %s'%('통과' if ok else '**실패**',title,more))
def game(home,n=12): return os.path.exists(home+'/playtest-%d/AKASHA-%d/AKASHA.exe'%(n,n))
first=base+'/run/AKASHA-game'; state['top']=11; run(); state['top']=12; run()
check('정하지 않으면 실행기 옆',game(first) and game(first,11) and not os.path.exists(config),sorted(os.listdir(first)))
open(first+'/내 메모.txt','w').write('x')
c=run('-move',base+'/게임 폴더'); os.path.exists(first+'/auto.log') and os.remove(first+'/auto.log'); second=base+'/게임 폴더/AKASHA-game'
check('같은 드라이브로 옮기기: 두 판 모두 가고, 모르는 파일은 남는다',c==0 and game(second) and game(second,11) and os.listdir(first)==['내 메모.txt'],read(second))
state['ranges']=[]; run(); check('다음에 켜도 그 자리를 쓰고 다시 받지 않는다',"받은 판 'playtest-12'" in read(second) and state['ranges']==[] and os.listdir(first)==['내 메모.txt'],read(second))
c=run('-move',second+'/playtest-12'); check('설치 폴더 안으로는 못 옮긴다',c==1 and game(second),read(second))
c=run('-move',os.environ['SystemRoot']+'/System32'); check('쓸 수 없는 폴더',c==1 and game(second) and '쓸 수 없습니다' in read(second),read(second))
held=open(second+'/playtest-12/AKASHA-12/AKASHA.exe','rb'); c=run('-move',base+'/other'); held.close()
check('게임이 켜져 있으면 못 옮긴다',c==1 and game(second) and game(second,11) and not os.path.exists(base+'/other/AKASHA-game'),read(second))
letter=next(x+':' for x in 'ZYXWVUT' if not os.path.exists(x+':/')); subprocess.run(['subst',letter,os.path.abspath(base+'/disk')],check=True); far=letter+'/AKASHA-game'
try:
    c=run('-move',letter+'\\','-halt'); check('옮기다 멈추면 원래대로',c==1 and game(second) and game(second,11) and not os.path.exists(far),read(second))
    open(second+'/playtest-13.zip.part','wb').write(ZIP[13][:700000])
    c=run('-move',letter+'\\'); check('다른 드라이브로 옮기기',c==0 and game(far) and game(far,11) and not game(second) and os.path.exists(far+'/playtest-13.zip.part'),read(far))
    same=open(far+'/playtest-12/AKASHA-12/AKASHA.exe','rb').read()==zipfile.ZipFile(io.BytesIO(ZIP[12])).read('AKASHA-12/AKASHA.exe'); check('옮긴 파일의 내용이 같다',same)
    state.update(top=13,ranges=[]); run(); check('받던 것도 이어서 받는다',game(far,13) and state['ranges']==['bytes=700000-'],read(far))
    state.update(mode='self'); run('-renew'); check('게임이 다른 드라이브에 있어도 실행기가 새것으로 바뀐다',open(mine,'rb').read()==NEW,read(far)); state.update(mode='')
finally: subprocess.run(['subst',letter,'/d'])
c=run(); check('드라이브가 빠지면 실행기 옆을 쓰고, 정한 자리는 잊지 않는다',c==0 and open(config,encoding='utf-8').read().upper().startswith(letter) and os.path.exists(first+'/auto.log'),read(first))
