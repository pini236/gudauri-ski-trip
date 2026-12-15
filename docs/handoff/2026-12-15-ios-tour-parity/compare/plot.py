import json, math, sys
from PIL import Image, ImageDraw
R='/home/user/gudauri-ski-trip/site/data/'
runs=json.load(open(R+'runs-and-lifts.json')); wn=json.load(open(R+'whats-new.json')); nr=json.load(open(R+'new-routes.json'))
routes={r['id']:r for r in nr['routes']} if isinstance(nr['routes'],list) else nr['routes']
items={i['id']:i for i in wn['items']}
def P(ll): lat,lon=ll; return (lon*math.cos(math.radians(42.49)), -lat)
def lines_of_piste(p):
    out=[]
    for s in p.get('segs',[]): out.append(s['g'])
    return out
stops=[('cover',None),('carpet','carpet'),('tbars','tbars'),('tatra-3','tatra-3'),('night','night'),('snow','snow'),('kobi-3','kobi-3')]
out=sys.argv[1]
for name,iid in stops:
    hl=[]
    if iid:
        it=items.get(iid) or next(i for i in wn['items'] if i['kind']==iid)
        for rid in it.get('routes',[]) or []:
            if rid in routes and routes[rid].get('g'): hl.append(routes[rid]['g'])
        lit={l['id']:l for l in nr.get('litLines',[])}
        if it.get('litLines') and all(i in lit for i in it['litLines']):
            for i in it['litLines']: hl.append(lit[i]['g'])
        else:
          for ref in it.get('refs',[]) or []:
            for p in runs['pistes']:
                if p['key']==ref or p.get('name')==ref: hl+=lines_of_piste(p)
    else:
        for it in wn['items']:
            if it.get('side')!='kobi':
                for rid in it.get('routes',[]) or []:
                    if rid in routes and routes[rid].get('g'): hl.append(routes[rid]['g'])
    pts=[P(q) for l in hl for q in l] or [P((42.49,44.49))]
    xs=[p[0] for p in pts]; ys=[p[1] for p in pts]
    cx=(min(xs)+max(xs))/2; cy=(min(ys)+max(ys))/2; span=max(max(xs)-min(xs),max(ys)-min(ys))*1.6+0.004
    W,H=390,520; s=min(W,H)/span
    T=lambda p:((p[0]-cx)*s+W/2,(p[1]-cy)*s+H/2)
    im=Image.new('RGB',(W,H),'white'); d=ImageDraw.Draw(im)
    for p in runs['pistes']:
        for g in lines_of_piste(p): d.line([T(P(q)) for q in g],fill=(170,185,210),width=2)
    for l in runs['lifts']:
        g=l.get('g') or []
        if len(g)>=2: d.line([T(P(q)) for q in g],fill=(90,90,90),width=1); d.ellipse([T(P(g[0]))[0]-3,T(P(g[0]))[1]-3,T(P(g[0]))[0]+3,T(P(g[0]))[1]+3],fill='black'); d.ellipse([T(P(g[-1]))[0]-3,T(P(g[-1]))[1]-3,T(P(g[-1]))[0]+3,T(P(g[-1]))[1]+3],fill='black')
    for g in hl: d.line([T(P(q)) for q in g],fill=(235,20,160),width=5)
    d.text((8,8),'data: '+name+' (pink), lifts black, runs grey; north up',fill='black')
    im.save(f'{out}/data-{name}.png')
print('ok')
