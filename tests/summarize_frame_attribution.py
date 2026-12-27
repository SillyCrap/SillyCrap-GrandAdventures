import json,sys,collections,statistics
rows=[json.loads(l) for l in open(sys.argv[1])]
rows=[r for r in rows if r['trace']['calls']]
print('Active sampled frames',len(rows))
def percentile(xs,q):
    return sorted(xs)[max(0,int(__import__('math').ceil(len(xs)*q))-1)] if xs else 0
for region in sorted(set(r['phase'] for r in rows)):
    rs=[r for r in rows if r['phase']==region]
    print(region,len(rs),'wall p50/p95/p99/max',*[round(percentile([r['wall'] for r in rs],q),2) for q in [.5,.95,.99,1]],'covered median',round(statistics.median(r['trace']['root_usec']/1000 for r in rs),2))
bad=[r for r in rows if r['wall']>50]
print('Over 50ms',len(bad))
for r in sorted(bad,key=lambda r:r['wall'],reverse=True)[:35]:
    t=r['trace'];covered=t['root_usec']/1000
    print(r['phase'],r['n'],'wall',round(r['wall'],2),'covered',round(covered,2),'residual',round(r['wall']-covered,2),'engine process/physics',round(r['process'],2),round(r['physics'],2),'pos',r['position'],'top',[(k,round(v[0]/1000,2),round(v[1]/1000,2),v[2]) for k,v in sorted(t['calls'].items(),key=lambda kv:kv[1][0],reverse=True)[:6]])
for label in sorted(set(k for r in rows for k in r['trace']['calls'])):
    normal=[r['trace']['calls'].get(label,[0,0,0])[0]/1000 for r in rows if r['wall']<=50]
    slow=[r['trace']['calls'].get(label,[0,0,0])[0]/1000 for r in bad]
    if max(normal+slow,default=0)<2:continue
    print('call',label,'normal median/max',round(statistics.median(normal),2),round(max(normal),2),'slow median/max',round(statistics.median(slow),2) if slow else 0,round(max(slow),2) if slow else 0)
