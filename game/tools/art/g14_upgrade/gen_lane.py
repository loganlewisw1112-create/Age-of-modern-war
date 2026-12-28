# Builds up14_models.gd (the REBUILD12 lane for the art upgrade) from the probe, the measured widths and the table below.
import json,re
P=json.load(open('probe.json')); J=json.load(open('jobs.json'))
units=[u['id'] for u in json.load(open('units.json',encoding='utf-8')) if u['id'] in J and u['id'] in P]
rs={m.group(1):float(m.group(2)) for m in re.finditer(r'UPG (\S+) width at 2\.0 = \d+ -> scale ([\d.]+)',open('measure.log').read())}
AIR={i for i in units if J[i][3]=='a_cg_cap_knife'}|{'a_transport_gunship','a_g71_conductor','cn_vanta_a'}
WPN={'mbt':'gun','ifv':'ac','a_apc':'mg','a_old_tank':'gun','a_sp_howitzer':'gun','a_spaag':'ac','a_g71_mlrs':'rocket','a_recon_car':'mg',
 'a_loiter_truck':'rocket','a_command_vehicle':'mg','a_g71_flame_tank':'auto','a_guided_arty':'gun','g71_hunter_tank':'gun','a_laser_tank':'beam',
 'a_mlrs':'rocket','g7_op_tactical_apc':'mg','g7_cn_strike_apc':'ac','a_g71_light_mech':'ac','a_attack_heli':'rocket','a_strike_jet':'rocket',
 'a_interceptor':'rocket','a_transport_gunship':'ac','cn_vanta_a':'ac','a_drone_strike':'rocket','a_uav':'rocket','a_g71_wingman':'rocket',
 'g71_ucav':'rocket','a_stormwing':'rocket','a_falcon':'rocket','a_cg_watch_rotor':'rocket','a_cg_qrf_vtol':'mg'}
# muzzle points read from the gun code where the front-most point is not the muzzle
MUZ={'a_apc':(2.38,0.45,2.78),'g7_op_tactical_apc':None,'a_recon_car':None,'a_command_vehicle':None,'a_g71_light_mech':(2.0,1.45,4.27),
 'a_g71_mlrs':None,'a_mlrs':None,'a_loiter_truck':None,'a_laser_tank':None}
KIND={'a_attack_heli':'heli','a_g71_medevac_heli':'heli','a_cg_watch_rotor':'heli','a_cg_medevac_hook':'heli','a_g71_light_mech':'walker2','g71_purge_bot':'hover','rifleman':'figure','a_vtol_dropship':'tilt','a_cg_qrf_vtol':'tilt','aw_canopy':'fan',
 'aw_pathmaker':'fan','aw_overlord':'fan','a_drone_frag':'quad','a_drone_emp':'quad','g7_a_fpv':'quad'}
REC={'mbt':0.35,'ifv':0.2,'a_apc':0.08,'a_old_tank':0.3,'a_sp_howitzer':0.45,'a_spaag':0.12,'a_guided_arty':0.45,'g71_hunter_tank':0.35,
 'g7_op_tactical_apc':0.08,'g7_cn_strike_apc':0.18,'a_g71_light_mech':0.1}
NOGEAR={'a_transport_gunship','a_g71_conductor','cn_vanta_a','aw_zenith','aw_meteor','aw_pathmaker','aw_overlord','aw_canopy','g13_basilisk'}
BORER={'a_mb_wraith':'Pipe-jacking microtunnelling machine (Herrenknecht AVN): slurry cutterhead, jacked shield, laser target',
 'a_mb_delver':'Articulated multi-shield tunnelling machine: three drums on steering rams (articulated shield patents)',
 'a_mb_atlas':'Earth-pressure-balance shield with segment erector and lining (Herrenknecht EPB Shield)'}
def v3(p): return 'Vector3(%.2f, %.2f, %.2f)'%tuple(p)
rows=[]; fns=[]; libs=sorted({P[i]['file'] for i in units})
for i in units:
    p=P[i]; c=p['cnt']; L,W,H=p['sz']; z0=p['lo'][2]
    air=i in AIR
    if i in KIND: kind=KIND[i]
    elif air: kind='heli' if c['hd'] and c.get('nb',0)>=3 and L>6 else ('prop' if c['hd'] else 'jet')
    else: kind='track' if c['lk'] else 'wheel'
    if kind=='figure': continue
    u={'fn':i,'kind':kind,'weapon':WPN.get(i,'none'),'cell':'auto'}
    sc=rs[i]/2.0 if air else 1.0
    if abs(sc-1.0)>0.004: u['scale']=round(sc,4)
    if u['weapon']!='none':
        m=MUZ.get(i) or p['front']
        u['muzzle']=m
        if i in REC: u['rec_m']=REC[i]
    fly=kind in('heli','tilt','quad','fan','prop','jet')
    if fly:
        u['shadow_sheet']=True
        gear=kind=='jet' and L>=4 and i not in NOGEAR
        glen=min(max(L*0.075,0.12),2.6) if gear else 0.0
        u['up']=round(max(0.0,-z0)+glen,3); u['glen']=round(glen,3); u['gear']=gear
        if 'muzzle' in u: u['muzzle']=[u['muzzle'][0],u['muzzle'][1],round(u['muzzle'][2]+u['up'],2)]
        fr={}
        if kind=='jet':
            fr={'taxi':{'landed':1.0,'move':1.0,'D':1.0},'roll':{'landed':1.0,'move':1.0,'trail':0.6},'landing':{'landed':1.0,'pitch':0.07},
                'burner':{'move':1.0,'trail':1.0},'drop':{'bay':1.0,'move':1.0},'hover':{'t':0.5},'hover_b':{'t':0.75}}
        else:
            fr={'hover':{'rot':0.25},'hover_b':{'rot':0.75},'landing':{'rot':0.5,'pitch':0.05},'sling':{'rot':0.25},'sling_b':{'rot':0.75},'sling_hook':{'rot':0.5}}
        u['frames']=fr
        if c['hd']:
            part={'heli':'rotor','tilt':'rotor','quad':'rotor','fan':'fan','prop':'prop'}[kind]
            u['spin']={'part':part,'blades':4 if kind=='heli' else int(c.get('nb',3)),'n':8}
    if kind=='track': u['pitch_m']=0.19; u['cycle_m']=0.76
    if i in BORER:
        # boring: the cutterhead turns (rot is one blade spacing per unit); the Delver also flexes (worm) and noses down (dive)
        fr={}
        for k in range(3): fr['bore_%d'%k]={'rot':round(k/3.0,3),'cut':0.0}
        for k in range(6): fr['bore12_%d'%k]={'rot':round(k/6.0,3)}
        if i=='a_mb_delver':
            for k in range(6): fr['worm_%d'%k]={'worm':round(k/6.0,3),'move':1.0,'D':round(k*0.127,3)}
            for k in range(6): fr['dive_%d'%k]={'dive':round((k+1)/6.0,3),'rot':round(k/6.0,3)}
        if i=='a_mb_atlas':
            for k in range(6): fr['bore12_%d'%k]['feed']=round(0.2+0.6*k/5.0,3)
        u['frames']=fr
    if kind=='wheel': u['wheel_r']=round(c.get('wr',0.5),3); u['wheel_sym']=8
    if kind=='hover': u['spin']={'part':'fan','blades':3,'n':8}
    u['refs']=['Owner-approved art upgrade sheet (lineup artifact v31, 2026-12-11)']
    if i in BORER:
        u['refs']=['Owner-approved borer redesign (lineup artifact v32, approved 2026-12-12)', BORER[i]]
    u['scale_note']=('Owner-set aircraft size: %.3f of the model.'%sc) if air else 'True size: one model metre is 9.8 px at 1x (owner, 2026-12-12).'
    rows.append((i,u)); fns.append((i,p['file'],p['fn']))
# Rows that differ from the rules above (2026-12-27): turning rotors and cutters, drilling strokes, engine and muzzle points that
# the measurement misses behind a tall fin, and no afterburner on propeller planes and airliners.
OVR=json.loads(r'''
{
 "a_cg_qrf_vtol": {"off": [0, 0], "muzzle": [7.1, 0.3, 0.86]},
 "a_cg_medevac_hook": {"off": [0, 0], "dmg_fire": [226, 40, 40]},
 "a_attack_heli": {"keep_team": true, "as_drawn": true},
 "a_drone_strike": {"keep_team": true, "as_drawn": true},
 "g7_a_fpv": {"keep_team": true, "as_drawn": true, "dmg_small": [-0.15, -0.16, 0.06]},
 "g7_cn_interceptor_drone": {"keep_team": true, "as_drawn": true, "dmg_small": [-0.3, 0.0, 0.05]},
 "a_transport_gunship": {
  "kind": "heli",
  "weapon": "mg",
  "muzzle": [
   4.55,
   0.0,
   0.92
  ],
  "rec_m": 0.08,
  "own_fx": true,
  "own_spin": true,
  "kick12": 0.03,
  "spin": {
   "part": "rotor",
   "blades": 5,
   "n": 8,
   "hz": {
    "idle": 18.0,
    "move": 20.0,
    "work": 18.0
   },
   "ramp_s": 2.5,
   "skip": [
    "landed",
    "parked",
    "unload"
   ]
  },
  "frames": {
   "hover": {
    "rot": 0.25
   },
   "hover_b": {
    "rot": 0.75
   },
   "landing": {
    "rot": 0.5,
    "pitch": 0.05
   },
   "idle_b": {
    "rot": 0.5,
    "t": 0.5
   },
   "sling": {
    "sling": 1.0,
    "rot": 0.25
   },
   "sling_b": {
    "sling": 1.0,
    "sway": 1.0,
    "move": 1.0,
    "rot": 0.75
   },
   "sling_hook": {
    "hook": 1.0,
    "rot": 0.5
   },
   "unload": {
    "landed": 1.0,
    "bay": 1.0
   }
  }
 },
 "a_g71_conductor": {
  "kind": "heli",
  "weapon": "ac",
  "muzzle": [
   4.3,
   0.0,
   0.82
  ],
  "rec_m": 0.1,
  "own_fx": true,
  "own_spin": true,
  "kick12": 0.06,
  "spin": {
   "part": "rotor",
   "blades": 4,
   "n": 8,
   "hz": {
    "idle": 18.0,
    "move": 20.0,
    "work": 18.0
   },
   "ramp_s": 2.5,
   "skip": [
    "landed",
    "parked"
   ]
  },
  "frames": {
   "hover": {
    "rot": 0.25
   },
   "hover_b": {
    "rot": 0.75
   },
   "landing": {
    "rot": 0.5,
    "pitch": 0.05
   },
   "idle_b": {
    "rot": 0.5,
    "t": 0.5
   }
  }
 },
 "cn_vanta_a": {
  "kind": "fan",
  "weapon": "ac",
  "muzzle": [
   8.0,
   0.0,
   0.55
  ],
  "rec_m": 0.3,
  "own_fx": true,
  "own_spin": true,
  "kick12": 0.08,
  "spin": {
   "part": "fan",
   "blades": 7,
   "n": 8,
   "hz": {
    "idle": 16.0,
    "move": 18.0,
    "work": 16.0
   },
   "ramp_s": 2.0,
   "skip": [
    "landed",
    "parked"
   ]
  },
  "frames": {
   "hover": {
    "rot": 0.25
   },
   "hover_b": {
    "rot": 0.75
   },
   "landing": {
    "rot": 0.5,
    "pitch": 0.05
   },
   "idle_b": {
    "rot": 0.5,
    "t": 0.5
   }
  }
 },
 "a_mb_wraith": {
  "spin": {
   "part": "cutter",
   "blades": 6,
   "n": 6,
   "hz": {
    "idle": 2.4,
    "move": 6.0,
    "work": 18.0
   },
   "ramp_s": 1.0,
   "skip": []
  }
 },
 "a_mb_delver": {
  "spin": {
   "part": "cutter",
   "blades": 4,
   "n": 6,
   "hz": {
    "idle": 0.4,
    "move": 1.2,
    "work": 3.2
   },
   "ramp_s": 2.0,
   "skip": [
    "move",
    "track_1",
    "track_2",
    "bore_0",
    "bore_1",
    "bore_2",
    "worm_0",
    "worm_1",
    "worm_2",
    "worm_3",
    "worm_4",
    "worm_5",
    "dive_0",
    "dive_1",
    "dive_2",
    "dive_3",
    "dive_4",
    "dive_5",
    "move12_0",
    "move12_1",
    "move12_2",
    "move12_3",
    "move12_4",
    "move12_5",
    "turn_l12",
    "turn_r12",
    "bore12_0",
    "bore12_1",
    "bore12_2",
    "bore12_3",
    "bore12_4",
    "bore12_5"
   ]
  }
 },
 "a_mb_atlas": {
  "spin": {
   "part": "cutter",
   "blades": 6,
   "n": 6,
   "hz": {
    "idle": 0.6,
    "move": 1.5,
    "work": 3.6
   },
   "ramp_s": 3.0,
   "skip": []
  }
 },
 "a_mb_viper": {
  "frames": {
   "bore_0": {
    "rot": 0.0
   },
   "bore_1": {
    "rot": 0.333
   },
   "bore_2": {
    "rot": 0.667
   },
   "bore12_0": {
    "rot": 0.0
   },
   "bore12_1": {
    "rot": 0.167
   },
   "bore12_2": {
    "rot": 0.333
   },
   "bore12_3": {
    "rot": 0.5
   },
   "bore12_4": {
    "rot": 0.667
   },
   "bore12_5": {
    "rot": 0.833
   }
  },
  "spin": {
   "part": "cutter",
   "blades": 6,
   "n": 6,
   "hz": {
    "idle": 6.0,
    "move": 12.0,
    "work": 24.0
   },
   "ramp_s": 1.0,
   "skip": []
  }
 },
 "a_mb_needle": {
  "frames": {
   "bore_0": {
    "stroke": 0.0
   },
   "bore_1": {
    "stroke": 0.5
   },
   "bore_2": {
    "stroke": 1.0
   },
   "bore12_0": {
    "stroke": 0.0
   },
   "bore12_1": {
    "stroke": 0.33
   },
   "bore12_2": {
    "stroke": 0.67
   },
   "bore12_3": {
    "stroke": 1.0
   },
   "bore12_4": {
    "stroke": 0.67
   },
   "bore12_5": {
    "stroke": 0.33
   }
  }
 },
 "a_airlift": {
  "no_burn": true
 },
 "a_awacs": {
  "no_burn": true
 },
 "a_falcon": {
  "muzzle": [
   2.4,
   2.6,
   1.48
  ],
  "noz": [
   [
    -7.0,
    0.5,
    0.04
   ],
   [
    -7.0,
    -0.5,
    0.04
   ]
  ],
  "eng_at": [
   -4.6,
   0.6,
   0.5
  ]
 },
 "a_stormwing": {
  "muzzle": [
   -1.8,
   5.5,
   1.65
  ],
  "noz": [
   [
    -6.0,
    0.0,
    0.02
   ]
  ],
  "eng_at": [
   -3.8,
   0.5,
   0.45
  ]
 }
}
''')
for i,u in rows: u.update(OVR.get(i,{}))
def gd(x,ind=2):
    if isinstance(x,bool): return 'true' if x else 'false'
    if isinstance(x,(int,float)): return repr(x)
    if isinstance(x,str): return json.dumps(x)
    if isinstance(x,(list,tuple)) and len(x)==3 and all(isinstance(q,(int,float)) for q in x): return v3(x)
    if isinstance(x,(list,tuple)): return '['+', '.join(gd(q) for q in x)+']'
    if isinstance(x,dict): return '{'+', '.join('%s: %s'%(json.dumps(k),gd(v)) for k,v in x.items())+'}'
    raise TypeError(x)
o=[]
o.append('## Art upgrade lane for tools/art/g12_rb.gd: the owner-approved upgrade models (lineup artifact v31) as REBUILD12 units.\n## GENERATED by gen_lane.py from probe.json and measure.log. Pose keys reach the shared helpers through upg_pose.gd.')
o.append('const M = preload("res://tools/art/g7_cn_mesh.gd")\nconst L = preload("res://tools/art/g12_lib.gd")\nconst AR = preload("res://tools/art/g12_rb_armor_models.gd")\nconst P = preload("upg_pose.gd")')
for f in libs: o.append('const %s = preload("%s")'%('U'+f[len('upg_models'):-3].upper() if f!='upg_models.gd' else 'U0', f))
o.append('const FLYK := ["heli", "tilt", "quad", "fan", "prop", "jet"]\n')
o.append('const UNITS := {')
for i,u in rows: o.append('	%s: %s,'%(json.dumps(i),gd(u)))
o.append('}\n')
o.append(open('lane_body.gd',encoding='utf-8').read())
for i,f,fn in fns:
    lib='U'+f[len('upg_models'):-3].upper() if f!='upg_models.gd' else 'U0'
    o.append('static func %s(S: Array, T: Dictionary, a := {}) -> void:\n	_w(S, T, a, %s, "%s", "%s")\n\n'%(i,lib,fn,i))
open('up14_models.gd','w',encoding='utf-8',newline='\n').write('\n'.join(o))
print(len(rows),'units;', {k:sum(1 for _,u in rows if u['kind']==k) for k in sorted({u['kind'] for _,u in rows})})
