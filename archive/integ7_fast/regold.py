import re,sys
O='C:/CODING/integ7_fast/'
def parse(f):
    d={}
    for l in open(O+f,encoding='utf-8',errors='replace'):
        m=re.match(r'GOLD61 (GOLD|FLAT) (\S+) ([0-9a-f]{64})',l)
        if m: d[(m[1],m[2])]=m[3]
    return d
a,b=parse('gold_run1.log'),parse('gold_run2.log')
print('run1',len(a),'run2',len(b),'identical',a==b)
if len(a)!=16 or a!=b: sys.exit(1)
p='C:/CODING/PROJECTS - CURRENTLY WORKING ON/RTS Age of Modern Warfare/game/tests/test_hot_state.gd'
t=open(p,encoding='utf-8').read()
for name,kind in (('GOLD','GOLD'),('GOLD_FLAT','FLAT')):
    s=t.index('const %s := {'%name); e=t.index('}',s)
    body=''.join('\t"%s": "%s",\n'%(k,a[(kind,k)]) for k in ['2k_fight/on','2k_fight/off','2k_mixed/on','2k_mixed/off','10k_fight/on','10k_fight/off','10k_march/on','10k_march/off'])
    t=t[:s]+'const %s := {\n'%name+body+t[e:]
note='''## GOLD + GOLD_FLAT re-baselined 2026-10-27 for G7 by ORCH on the owner's G7 scope ("start G7"; G7 changes the sim on
## purpose: wounds, senses, squads, spawn facing, counter-nanite line) and the owner's order to finish now. Values: two
## independent parallel runs of .plan/gold61.gd on the same tree, 2026-10-27 ~13:47-14:00 UTC, all 16 hashes identical
## (C:/CODING/integ7_fast/gold_run1.log, gold_run2.log).
'''
t=t.replace('const GOLD := {',note+'const GOLD := {',1)
open(p,'w',encoding='utf-8',newline='').write(t)
print('updated')
