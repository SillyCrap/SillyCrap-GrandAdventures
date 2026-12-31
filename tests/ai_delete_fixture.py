"""Loopback-only fictional model inventory; never contacts Ollama or deletes files."""
import http.server,json,sys,threading,time
port=int(sys.argv[1]);log=sys.argv[2]
lock=threading.Lock()
def row(name,digest,size=4700000000,**kwargs):
 return {'model':name,'name':name,'size':size,'digest':digest*64,'details':{'format':'gguf'},**kwargs}
rows=[row('qwen2.5:7b','a'),row('qwen2.5:3b','b',1900000000),row('bad-cloud','c',100),row('relay','d',100,remote_host='https://example.invalid'),row('same-tag','e',100)]
def record(method,path,body=None):
 with lock,open(log,'a') as f:f.write(json.dumps({'method':method,'path':path,'body':body})+'\n')
class H(http.server.BaseHTTPRequestHandler):
 protocol_version='HTTP/1.1'
 def log_message(self,*a):pass
 def answer(self,value,code=200):
  data=json.dumps(value).encode();self.send_response(code);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(data)));self.end_headers();self.wfile.write(data)
 def body(self):return json.loads(self.rfile.read(int(self.headers.get('Content-Length','0'))))
 def do_GET(self):
  record('GET',self.path)
  if self.path=='/api/tags':self.answer({'models':rows})
  elif self.path=='/api/ps':self.answer({'models':[rows[1]]})
  elif self.path=='/api/v1/models':self.answer({'models':[{'type':'llm','format':'gguf','size_bytes':1000,'key':'qwen/lm','loaded_instances':[]}]})
  elif self.path=='/v1/models':self.answer({'data':[{'id':'qwen/lm'}]})
  elif self.path=='/qa/change':
   with lock:rows[-1]['digest']='f'*64
   self.answer({'ok':True})
  else:self.send_error(404)
 def do_POST(self):
  data=self.body();record('POST',self.path,data)
  if self.path=='/api/show':self.answer({'model':data['model'],'model_info':{'general.architecture':'qwen2'},'capabilities':['completion'],'details':{'format':'gguf'}})
  elif self.path=='/api/chat':
   time.sleep(.5);self.answer({'model':data['model'],'done':True,'done_reason':'stop','message':{'role':'assistant','content':'Hello'}})
  else:self.send_error(404)
 def do_DELETE(self):
  data=self.body();record('DELETE',self.path,data)
  if self.path!='/api/delete':self.send_error(404);return
  with lock:
   matching=[x for x in rows if x['model']==data.get('model')]
   if len(matching)!=1:self.send_error(404);return
   rows.remove(matching[0])
  self.send_response(200);self.send_header('Content-Length','0');self.end_headers()
http.server.ThreadingHTTPServer(('127.0.0.1',port),H).serve_forever()
