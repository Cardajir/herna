import json,sys,os,urllib.request as u
from concurrent.futures import ThreadPoolExecutor as T
def get(url,p):
    os.makedirs(os.path.dirname(p),exist_ok=True)
    if os.path.exists(p): return
    r=u.Request(url,headers={'User-Agent':'asset-fetch'})
    open(p,'wb').write(u.urlopen(r).read())
jobs=[]
for a in sys.argv[1:]:
    n,res=(a.split(':')+['1k'])[:2]
    d=json.loads(u.urlopen(u.Request('https://api.polyhaven.com/files/'+n,headers={'User-Agent':'asset-fetch'})).read())
    g=d['gltf'][res]['gltf']
    jobs.append((g['url'],f'/tmp/ph/{n}/{n}.gltf'))
    for k,v in g['include'].items(): jobs.append((v['url'],f'/tmp/ph/{n}/{k}'))
with T(8) as t: list(t.map(lambda j:get(*j),jobs))
