import sys; sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
import bot_playtest as b
bad=[]
for lv in b.L:
    w,h=lv['w'],lv['h']; t=b.parse(lv['tiles']); [x.__setitem__(0,'h') for x in t if x[0]=='g']; sol=[int(v) for r in lv['sol'] for v in r.split()]
    s=[list(x) for x in t]
    for i,x in enumerate(s): x[1]=sol[i]
    wet,_,_=b.flow(s,w,h)
    u=[list(x) for x in t]
    for i,x in enumerate(u):
        if i in wet or x[0]=='L': x[1]=sol[i]
    wet2,f,bd=b.flow(u,w,h)
    tg={i for i,x in enumerate(u) if x[0] in b.TARGETS}
    if f!=tg or bd: bad.append(lv['id'])
print(bad)
