"""Independent floor plan and queue invariants. No Godot dependency."""
from pathlib import Path
import re
from itertools import product
src=Path('scripts/maps/club_nova/world/grid.gd').read_text()
rows=re.findall(r'"([#A-Z.s@]+)"',src.split('const DIRS')[0])
assert len(rows)==72 and all(len(r)==51 for r in rows)
tiles={(x,y):c for y,row in enumerate(rows) for x,c in enumerate(row)}
gates=re.search('GATES = "(.*)"',src)[1]
shops=re.search('STATIONS = "(.*)"',src)[1]
assert set(tiles.values())==set(gates+shops+'#.s@CP')
start=next(p for p,c in tiles.items() if c=='@')
def adj(p):
    x,y=p
    return [(x+1,y),(x-1,y),(x,y+1),(x,y-1)]
for state in product([False,True],repeat=len(gates)):
    opened=''.join(k for i,k in enumerate(gates) if state[i])
    queue=[start]
    seen=set(queue)
    for p in queue:
        for q in adj(p):
            if q not in seen and tiles[q] in '.@s'+opened:
                seen.add(q)
                queue.append(q)
    spawns=[p for p in seen if tiles[p]=='s']
    assert len(spawns)>=4
    assert all(any((x-u)**2+(y-v)**2>=25 for x,y in spawns) for u,v in seen)
    reachable={tiles[q] for p in seen for q in adj(p)}
    if not opened: assert set('HTQAEFD')<=reachable
    assert any(y>=35 for x,y in seen)==('V' in opened)
    assert any(y>=56 for x,y in seen)==('V' in opened and 'L' in opened)
    assert ((43,10) in seen)==((35,10) in seen)
    assert ((45,39) in seen)==('V' in opened)
    assert ((47,64) in seen)==('V' in opened and 'L' in opened)
    if opened==gates:
        assert set(shops)<=reachable
        assert all(p in seen for p,c in tiles.items() if c in '.@s'+opened)
caps = (10,16,25,30,40,50,60,75,90)
for cap in caps:
    for wave in range(1,101):
        if wave in (10,15,20):
            continue  # Boss encounters have their own queues.
        pending=total=5+3*wave if wave<=30 else 155+3*(wave-31)
        limit=min(cap,{8:6,11:9}.get(wave,90))
        active=killed=0
        while killed<total:
            n=min(limit-active,pending)
            pending-=n
            active+=n
            assert active==min(limit,total-killed) and active+pending+killed==total
            deaths=min(active,1+(killed%13))
            active-=deaths
            killed+=deaths
        assert active==pending==0
print(f'{2**len(gates)} gate combinations and {97*len(caps)} wave queue simulations passed')

# Check packaged resources and image cell boundaries without Pillow or imports.
import struct
for src in [*Path('scripts').rglob('*.gd'), *Path('tests').glob('*.gd'), *Path('.').glob('*.tscn'), *Path('scripts').rglob('*.tscn'), Path('project.godot')]:
    for path in re.findall(r'"res://([^"]+)"',src.read_text()):
        if path != 'sound/':
            assert Path(path).is_file(), (src,path)
image_sizes = [
    ('club',256,160), ('dj',768,240), ('dj_meter',864,42), ('supply',32,32), ('type',96,48), ('logo',208,76), ('dusk',480,270),
    ('weapons/blade',128,120), ('enemies/dead_air',384,96),
    ('encore',128,96), ('dance',192,64), ('crowd',96,40), ('speakers',128,64),
    ('enemies/marshal',256,96), ('switchman',384,96), ('terminal',240,132),
    ('bug',40,20), ('weapons/launcher',128,96), ('park',960,80), ('siege',960,80), ('winter',960,80),
    ('bartender',768,144), ('perk_icons',80,16), ('web',64,64),
]
image_sizes.extend((f'enemies/dragon{i}',384,64) for i in range(5))
image_sizes.extend([('palms',480,270),('skyline',480,270)])
image_sizes.extend((f'enemies/{name}',192,64) for name in ('clubgoer','runner','bouncer','mage','spider','fan'))
image_sizes.extend((f'weapons/{name}',1024,120) for name in ('pistol','shotgun','smg','rifle'))
image_sizes.extend((f'weapons/{name}_mod',1024 if name!='blade' else 128,360)
                   for name in ('pistol','shotgun','smg','rifle','blade'))
image_sizes.extend((f'enemies/de_dust_2x2/{name}',384 if name in ('scorpion','drone') else 256,64)
                   for name in ('mumiya','terrorist','steroidos','scorpion','desert_mage','drone'))
for name,w,h in image_sizes:
    data=Path('art',name+'.png').read_bytes()
    assert struct.unpack('>II',data[16:24])==(w,h)
for name in [f"mod_{slot}_{tier}" for slot in range(5) for tier in range(1,4)] + '0 1 2 3 4 click load step pain buy kill hex flare bite wave wave_clear note vinyl pop warp supply afterglow midnight_run wave_break intro_spiders intro_mages intro_boss overdrive clubgoer runner bouncer mage spider fan dead_air hum dragon static_riot intro_dragons intro_matrix day_off red_alert phone_ring offer escape'.split():
    data=Path('sound',name+'.ogg').read_bytes()
    assert data[:4]==b'OggS' and b'vorbis' in data[:100]
for filename,table in [('maps/club_nova/world/club','SIGNS'),('gameplay/economy','PRICES'),('gameplay/economy','ITEMS')]:
    data=Path('scripts',filename+'.gd').read_text().split('const '+table+' = {')[1].split('}')[0]
    assert set(re.findall('"([A-Z])":',data))==set(gates+shops)
print('Resource paths, image sizes, Ogg headers and station tables passed')
