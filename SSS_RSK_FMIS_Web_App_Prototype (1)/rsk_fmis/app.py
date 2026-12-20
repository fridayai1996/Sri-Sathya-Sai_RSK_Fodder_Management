import os,sqlite3,csv,io,datetime,secrets
from functools import wraps
from flask import Flask,request,session,redirect,url_for,render_template_string,Response,abort,flash
from werkzeug.security import generate_password_hash,check_password_hash
app=Flask(__name__);app.secret_key=os.getenv('SECRET_KEY',secrets.token_hex(32));DB=os.getenv('FMIS_DB','fmis.sqlite3')
FIELDS=[('cattle','Cattle (number)'),('buffalo','Buffaloes (number)'),('sheep','Sheep (number)'),('goats','Goats (number)'),('dry_need','Dry fodder needed for 30 days (MT)'),('dry_have','Dry fodder available now (MT)'),('green_need','Green fodder needed for 30 days (MT)'),('green_have','Green fodder available now (MT)'),('farmer_acres','Individual farmers fodder area sown (acres)'),('farmer_expected','Individual expected fodder (MT)'),('community_acres','Community fodder area sown (acres)'),('community_expected','Community expected fodder (MT)'),('tank_proposed','Tank-bed / common land proposed (acres)'),('tank_sown','Tank-bed / common land actually sown (acres)'),('tank_expected','Expected fodder from sown common land (MT)'),('seed_received','Fodder seed received (kg)'),('seed_distributed','Fodder seed distributed (kg)'),('seed_required','Additional seed required (kg)'),('trough_total','Total cattle troughs'),('trough_water','Troughs filled with water'),('trough_repair','Troughs needing repairs')]
INTS={'cattle','buffalo','sheep','goats','trough_total','trough_water','trough_repair'}
CSS='''<style>body{font:15px system-ui;margin:0;background:#f6f8fa;color:#172333}header{background:#163d55;color:white;padding:16px 5%}main{max-width:1100px;margin:24px auto;padding:0 18px}.card{background:white;padding:22px;border-radius:12px;margin-bottom:16px;box-shadow:0 1px 5px #dce1e5}input,select,textarea{padding:10px;border:1px solid #bac6ce;border-radius:6px;width:100%;box-sizing:border-box}label{display:block;margin:12px 0;font-weight:600}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:12px}.stat{background:#eef6f7;padding:18px;border-radius:9px}.stat b{font-size:25px;display:block}button,.btn{background:#126c79;color:white;border:0;border-radius:6px;padding:11px 16px;display:inline-block;text-decoration:none;cursor:pointer}nav a{color:white;margin-right:18px}table{border-collapse:collapse;width:100%;font-size:13px}th,td{padding:9px;border-bottom:1px solid #ddd;text-align:left}th{background:#edf2f4}.warn{color:#b04421}.ok{color:#18734b}.msg{background:#fff4cc;padding:12px;border-radius:8px}@media(max-width:700px){table{display:block;overflow:auto}}</style>'''
BASE='''<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1"><title>SSS RSK FMIS</title>'''+CSS+'''</head><body><header><b>SSS District · RSK Fodder Management</b><nav>{% if session.get('uid') %}<a href="{{url_for('dashboard')}}">Dashboard</a><a href="{{url_for('entry')}}">New report</a><a href="{{url_for('export')}}">CSV export</a>{% if session.get('role')=='admin' %}<a href="{{url_for('users')}}">Users</a>{% endif %}<a href="{{url_for('logout')}}">Logout</a>{% endif %}</nav></header><main>{% with messages=get_flashed_messages() %}{% for m in messages %}<p class="msg">{{m}}</p>{% endfor %}{% endwith %}{{body|safe}}</main></body></html>'''
def db():
 c=sqlite3.connect(DB);c.row_factory=sqlite3.Row;return c
def init():
 with db() as c:
  c.execute('CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY,username TEXT UNIQUE,password TEXT,role TEXT,mandal TEXT,rsk TEXT)')
  c.execute('CREATE TABLE IF NOT EXISTS villages(id INTEGER PRIMARY KEY,mandal TEXT NOT NULL,rsk TEXT NOT NULL,gp TEXT NOT NULL,village TEXT NOT NULL,UNIQUE(rsk,gp,village))')
  cols=','.join(k+' REAL NOT NULL DEFAULT 0' for k,_ in FIELDS)
  c.execute('CREATE TABLE IF NOT EXISTS reports(id INTEGER PRIMARY KEY,village_id INTEGER NOT NULL,period TEXT NOT NULL,seed_variety TEXT,mitigation TEXT,remarks TEXT,status TEXT NOT NULL DEFAULT "Submitted",created_by INTEGER,updated_at TEXT,'+cols+',UNIQUE(village_id,period))')
  if not c.execute('SELECT 1 FROM users').fetchone():
   pw=os.getenv('ADMIN_PASSWORD')
   if not pw: raise RuntimeError('Set ADMIN_PASSWORD environment variable before first start')
   c.execute('INSERT INTO users(username,password,role,mandal,rsk) VALUES(?,?,?,?,?)',('admin',generate_password_hash(pw),'admin','',''))
def page(body,**kw):return render_template_string(BASE,body=render_template_string(body,**kw))
def auth(f):
 @wraps(f)
 def inner(*a,**k):
  if not session.get('uid'):return redirect(url_for('login'))
  return f(*a,**k)
 return inner
def allowed(v):return session.get('role')=='admin' or (session.get('role')=='mandal' and v['mandal']==session.get('mandal')) or (session.get('role')=='field' and v['rsk']==session.get('rsk'))
@app.route('/login',methods=['GET','POST'])
def login():
 if request.method=='POST':
  with db() as c:u=c.execute('SELECT * FROM users WHERE username=?',(request.form.get('username'),)).fetchone()
  if u and check_password_hash(u['password'],request.form.get('password','')):
   session.clear();session.update(uid=u['id'],role=u['role'],mandal=u['mandal'],rsk=u['rsk']);return redirect(url_for('dashboard'))
  flash('Invalid credentials')
 return page('<div class="card"><h2>Secure login</h2><form method="post"><label>Username<input name="username" required></label><label>Password<input type="password" name="password" required></label><button>Sign in</button></form></div>')
@app.route('/logout')
def logout():session.clear();return redirect(url_for('login'))
@app.route('/')
@auth
def dashboard():
 with db() as c:
  vs=[dict(x) for x in c.execute('SELECT * FROM villages') if allowed(x)]
  ids=[v['id'] for v in vs];period=request.args.get('period',datetime.date.today().strftime('%Y-%m'))
  reports=[dict(r) for r in c.execute('SELECT reports.*,villages.mandal,villages.rsk,villages.gp,villages.village FROM reports JOIN villages ON reports.village_id=villages.id WHERE period=?',(period,)) if r['village_id'] in ids]
 for r in reports:
  r['dry_gap']=r['dry_have']-r['dry_need'];r['green_gap']=r['green_have']-r['green_need'];r['seed_balance']=r['seed_received']-r['seed_distributed'];r['empty_troughs']=r['trough_total']-r['trough_water'];r['critical']=r['dry_have']<r['dry_need']/2 or r['green_have']<r['green_need']/2
 def total(k):return round(sum(r[k] for r in reports),2)
 stats=[('Assigned villages',len(vs)),('Submitted villages',len(reports)),('Pending villages',max(0,len(vs)-len(reports))),('Cattle + buffaloes',int(total('cattle')+total('buffalo'))),('Sheep + goats',int(total('sheep')+total('goats'))),('Dry fodder gap (MT)',round(total('dry_have')-total('dry_need'),2)),('Green fodder gap (MT)',round(total('green_have')-total('green_need'),2)),('Seed balance (kg)',round(total('seed_received')-total('seed_distributed'),2)),('Empty troughs',int(total('empty_troughs'))),('Potential critical shortages',sum(r['critical'] for r in reports))]
 return page('''<div class="card"><h2>District / Mandal Dashboard</h2><form method="get">Reporting month <input type="month" name="period" value="{{period}}" style="max-width:200px"><button>View</button></form><p>Fodder gap = available minus 30-day requirement. Negative means deficit. Critical flags are preliminary and require verification.</p><div class="grid">{% for label,n in stats %}<div class="stat">{{label}}<b>{{n}}</b></div>{% endfor %}</div></div><div class="card"><h3>Village reports</h3><table><tr><th>Mandal</th><th>RSK</th><th>GP</th><th>Village</th><th>Dry gap MT</th><th>Green gap MT</th><th>Empty troughs</th><th>Status</th><th>Action</th></tr>{% for r in reports %}<tr><td>{{r.mandal}}</td><td>{{r.rsk}}</td><td>{{r.gp}}</td><td>{{r.village}}</td><td>{{r.dry_gap}}</td><td>{{r.green_gap}}</td><td>{{r.empty_troughs}}</td><td>{{r.status}}</td><td><a href="{{url_for('entry',village_id=r.village_id,period=period)}}">View/edit</a>{% if session.role in ['admin','mandal'] and r.status!='Verified' %} · <a href="{{url_for('verify',rid=r.id)}}">Verify</a>{% endif %}</td></tr>{% endfor %}</table></div>''',period=period,stats=stats,reports=reports)
@app.route('/entry',methods=['GET','POST'])
@auth
def entry():
 with db() as c:
  villages=[dict(v) for v in c.execute('SELECT * FROM villages ORDER BY mandal,rsk,gp,village') if allowed(v)]
  vid=request.values.get('village_id',type=int) or (villages[0]['id'] if villages else None);period=request.values.get('period') or datetime.date.today().strftime('%Y-%m')
  v=next((v for v in villages if v['id']==vid),None)
  if not v:return page('<div class="card">No assigned village. Ask district administrator to upload village master data.</div>')
  existing=c.execute('SELECT * FROM reports WHERE village_id=? AND period=?',(vid,period)).fetchone()
  if request.method=='POST':
   if existing and existing['status']=='Verified' and session['role']=='field':abort(403)
   values={}
   try:
    for k,_ in FIELDS:
     val=float(request.form.get(k,'0'))
     if val<0 or (k in INTS and not val.is_integer()):raise ValueError(k)
     values[k]=val
    if values['trough_water']>values['trough_total'] or values['trough_repair']>values['trough_total'] or values['seed_distributed']>values['seed_received']:raise ValueError('Check trough and seed totals')
   except ValueError as e:flash('Invalid numeric data: '+str(e));return redirect(url_for('entry',village_id=vid,period=period))
   keys=list(values);meta=[request.form.get('seed_variety',''),request.form.get('mitigation',''),request.form.get('remarks','')]
   if existing:
    c.execute('UPDATE reports SET '+','.join(k+'=?' for k in keys)+',seed_variety=?,mitigation=?,remarks=?,status="Submitted",updated_at=? WHERE id=?',list(values.values())+meta+[datetime.datetime.now().isoformat(),existing['id']])
   else:
    c.execute('INSERT INTO reports(village_id,period,created_by,updated_at,seed_variety,mitigation,remarks,'+','.join(keys)+') VALUES('+','.join('?' for _ in range(7+len(keys)))+')',[vid,period,session['uid'],datetime.datetime.now().isoformat()]+meta+list(values.values()))
   flash('Report saved');return redirect(url_for('dashboard',period=period))
  row=dict(existing) if existing else {}
 return page('''<div class="card"><h2>Village fodder report</h2><form method="get"><label>Village<select name="village_id">{% for v in villages %}<option value="{{v.id}}" {% if v.id==vid %}selected{% endif %}>{{v.mandal}} / {{v.rsk}} / {{v.gp}} / {{v.village}}</option>{% endfor %}</select></label><label>Reporting month<input type="month" name="period" value="{{period}}"></label><button>Load report</button></form></div><div class="card"><h3>{{v.village}} — {{period}}</h3><form method="post"><input type="hidden" name="village_id" value="{{vid}}"><input type="hidden" name="period" value="{{period}}"><div class="grid">{% for key,label in fields %}<label>{{label}}<input type="number" min="0" step="{{'1' if key in ints else '0.01'}}" name="{{key}}" value="{{row.get(key,0)}}" required></label>{% endfor %}</div><label>Seed variety needed<input name="seed_variety" value="{{row.get('seed_variety','')}}"></label><label>Drought / El Niño measures taken<textarea name="mitigation">{{row.get('mitigation','')}}</textarea></label><label>Remarks / assistance required<textarea name="remarks">{{row.get('remarks','')}}</textarea></label><button {% if row.get('status')=='Verified' and session.role=='field' %}disabled{% endif %}>Submit report</button></form></div>''',villages=villages,vid=vid,period=period,v=v,row=row,fields=FIELDS,ints=INTS)
@app.route('/verify/<int:rid>')
@auth
def verify(rid):
 if session['role'] not in ('admin','mandal'):abort(403)
 with db() as c:
  r=c.execute('SELECT reports.*,villages.mandal,villages.rsk FROM reports JOIN villages ON villages.id=reports.village_id WHERE reports.id=?',(rid,)).fetchone()
  if not r or not allowed(r):abort(403)
  c.execute('UPDATE reports SET status="Verified" WHERE id=?',(rid,))
 flash('Report verified');return redirect(url_for('dashboard'))
@app.route('/export')
@auth
def export():
 with db() as c:rows=[dict(r) for r in c.execute('SELECT reports.*,villages.mandal,villages.rsk,villages.gp,villages.village FROM reports JOIN villages ON villages.id=reports.village_id') if allowed(r)]
 out=io.StringIO();columns=list(rows[0]) if rows else ['No reports'];writer=csv.DictWriter(out,fieldnames=columns);writer.writeheader();writer.writerows(rows)
 return Response(out.getvalue(),mimetype='text/csv',headers={'Content-Disposition':'attachment; filename=rsk_fodder_reports.csv'})
@app.route('/users',methods=['GET','POST'])
@auth
def users():
 if session['role']!='admin':abort(403)
 if request.method=='POST':
  kind=request.form.get('kind')
  with db() as c:
   try:
    if kind=='user':
     role=request.form['role'];mandal=request.form.get('mandal','').strip();rsk=request.form.get('rsk','').strip()
     if role not in ('admin','mandal','field') or (role=='mandal' and not mandal) or (role=='field' and not rsk):raise ValueError('Role and scope required')
     if len(request.form['password'])<12:raise ValueError('Password must have at least 12 characters')
     c.execute('INSERT INTO users(username,password,role,mandal,rsk) VALUES(?,?,?,?,?)',(request.form['username'],generate_password_hash(request.form['password']),role,mandal,rsk))
    else:
     c.execute('INSERT INTO villages(mandal,rsk,gp,village) VALUES(?,?,?,?)',tuple(request.form[k].strip() for k in ('mandal','rsk','gp','village')))
    flash('Saved')
   except (sqlite3.IntegrityError,ValueError) as e:flash('Could not save: '+str(e))
 return page('''<div class="card"><h2>District administration</h2><p>Enter the official RSK / village mapping before rollout. Each village is one reporting unit.</p><h3>Add village</h3><form method="post"><input type="hidden" name="kind" value="village"><div class="grid">{% for k in ['mandal','rsk','gp','village'] %}<label>{{k|title}}<input name="{{k}}" required></label>{% endfor %}</div><button>Add village</button></form></div><div class="card"><h3>Create user</h3><form method="post"><input type="hidden" name="kind" value="user"><label>Username<input name="username" required></label><label>Temporary password (12+ characters)<input type="password" name="password" required></label><label>Role<select name="role"><option value="field">Field / RSK</option><option value="mandal">Mandal verifier</option><option value="admin">District admin</option></select></label><label>Mandal (for mandal verifier)<input name="mandal"></label><label>RSK code (for field user)<input name="rsk"></label><button>Create user</button></form></div>''')
if __name__=='__main__':
 init();app.run(host='127.0.0.1',port=int(os.getenv('PORT',5000)),debug=False)
