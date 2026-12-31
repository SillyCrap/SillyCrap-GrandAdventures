import http.server,json,threading,time,sys
rows=[{'model':'qwen2.5:7b','size':4700000000,'digest':'a'*64,'details':{'format':'gguf'}},{'model':'bad-embedding','size':10,'digest':'b'*64,'details':{'format':'gguf'}},{'model':'bad-alias-cloud','size':100,'digest':'c'*64,'details':{'format':'gguf'}},{'model':'hidden-remote','size':100,'digest':'c'*64,'details':{'format':'gguf'},'remote_host':'remote'}]
lm=[{'key':'qwen/local','size_bytes':100,'type':'llm','format':'gguf','loaded_instances':[{'id':'qwen/local@q4'}]},{'key':'private/model','size_bytes':200,'type':'llm','format':'gguf','loaded_instances':[]},{'key':'bad/embed','size_bytes':100,'type':'embedding','format':'gguf','loaded_instances':[]},{'key':'bad/relay','size_bytes':100,'type':'llm','format':'gguf','loaded_instances':[],'remote_host':'https://example.invalid'}]
requests=[]
class H(http.server.BaseHTTPRequestHandler):
 protocol_version="HTTP/1.1"
 def log_message(self,*a):pass
 def send_json(self,body):
  data=json.dumps(body).encode();self.send_response(200);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(data)));self.end_headers();self.wfile.write(data)
 def do_GET(self):
  requests.append(self.path)
  if self.path=='/api/tags':self.send_json({'models':rows})
  elif self.path=='/api/v1/models':self.send_json({'models':lm})
  elif self.path=='/v1/models':self.send_json({'data':[{'id':'qwen/local@q4'},{'id':'private/model'},{'id':'bad/embed'},{'id':'bad/relay'},{'id':'qwen/local','remote_host':'https://example.invalid'}]})
  else:self.send_error(404)
 def do_POST(self):
  data=json.loads(self.rfile.read(int(self.headers['Content-Length']))); requests.append(self.path+':'+data['model'])
  name=data['model']
  if self.path=='/api/show':self.send_json({'model':name,'model_info':{'general.architecture':'qwen2'},'details':{'format':'gguf'},'capabilities':['completion'] if name!='bad-embedding' else ['embedding']})
  elif self.path=='/api/pull':
   self.send_response(200); self.send_header('Content-Type','application/x-ndjson');self.send_header('Transfer-Encoding','chunked');self.end_headers()
   try:
    for payload in [{'status':'pulling manifest'},{'status':'pulling file','total':100,'completed':20,'digest':'sha256:a'},{'status':'pulling file','total':100,'completed':90,'digest':'sha256:a'}]:
     chunk=(json.dumps(payload)+'\n').encode();self.wfile.write(('%x\r\n'%len(chunk)).encode()+chunk+b'\r\n'); self.wfile.flush();time.sleep(.1)
    if name=='qwen2.5:1.5b':
     time.sleep(3)
    rows.append({'model':name,'size':986000000,'digest':'d'*64,'details':{'format':'gguf'}})
    chunk=b'{"status":"success"}\n';self.wfile.write(('%x\r\n'%len(chunk)).encode()+chunk+b'\r\n0\r\n\r\n');self.wfile.flush()
   except (BrokenPipeError,ConnectionResetError):pass
  elif self.path=='/v1/chat/completions':
   self.send_json({'model':name if name=='qwen/local@q4' else 'wrong', 'choices':[{'finish_reason':'stop','message':{'role':'assistant','content':json.dumps({'id':'F1','quip':'Larry might need a larger pair of spectacles.'}) if any('Public cast' in row.get('content','') for row in data.get('messages',[])) else 'Hi there!'}}]})
  else:self.send_error(404)
http.server.ThreadingHTTPServer(('127.0.0.1',int(sys.argv[1])),H).serve_forever()
