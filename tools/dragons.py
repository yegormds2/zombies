"""Four poses per hatchling, with five different wing, horn and crest designs."""
from PIL import Image, ImageDraw
from math import sin

def hatchling(index, palette):
    dark, skin, light, wing, eye = ['#'+c for c in palette.split()]
    ink = '#110926'
    sheet = Image.new('RGBA',(384,64))
    for frame in range(4):
        d = ImageDraw.Draw(sheet)
        x = 48+96*frame
        y = [30,27,32,29][frame]
        def poly(points, fill, outline=ink):
            d.polygon([(x+a,y+b) for a,b in points],fill,outline)
        def oval(a,b,w,h,fill,outline=ink):
            d.ellipse((x+a,y+b,x+a+w,y+b+h),fill,outline)
        # Spade tail curls behind the feet.
        tail = [(x+round(15*sin(j*.16+frame*.5)),y+9+j) for j in range(20)]
        for w,c in [(6,ink),(4,skin),(1,light)]:
            d.line(tail,c,w)
        u,v = tail[-1]
        d.polygon([(u-5,v-2),(u+4,v-4),(u+2,v+3)],light,ink)
        for s in [-1,1]:
            def side(pts,c,edge=ink):
                poly([(a*s,b) for a,b in pts],c,edge)
            h = [-23,5,-26,-11][frame]+index
            span = [44,46,39,42][frame]-index
            tip = (span,h+10)
            elbow = (28,h)
            points = [(7,5),(14,h//2),elbow,(36,h+2),tip]
            if index==1:
                points.extend([(39,h+11),(44,h+19),(31,h+16)])
            if index==3:
                points.extend([(38,h+12),(44,h+21),(36,h+18),(40,h+25)])
            points.extend([(30,h+15),(27,h+22),(19,h+18),(9,13)])
            side(points,wing)
            side([(8,8),(15,h//2-3),(28,h-3),(37,h),tip,(29,h+2),(18,h//2+1)],skin)
            side([(15,h//2-3),(23,h-6-index),(21,h//2)],light)
            for end in [(27,h+21),(17,h+15)]:
                side([elbow,(25,h+2),end],dark,dark)
            side([(5,12),(12,11),(14,22),(9,19),(5,22)],skin)
            for i in [9,12]:
                side([(i,18),(i+2,18),(i+2,23)],eye,None)
        oval(-10,0,20,20,skin)
        oval(-6,5,12,14,light)
        for j in range(9,17,3):
            d.line((x-4,y+j,x+4,y+j),dark)
        for s in [-1,1]:
            horns = [[(6,-9),(17,-22),(14,-8)],[(5,-9),(9,-23),(15,-15),(11,-17),(13,-7)],
                     [(6,-8),(21,-13),(17,-5)],[(4,-6),(8,-22),(11,-12),(15,-18),(14,-6)],
                     [(4,-8),(17,-18),(22,-19),(17,-11),(12,-6)]]
            side(horns[index],light)
            side([(7,-6),(20,-7),(14,-1),(17,3),(9,4)],wing)
        oval(-13,-12,26,19,skin)
        for j in range(-index,index+1,2):
            poly([(j*2-3,-10),(j*3,-17-index+abs(j)),(j*2+3,-10)],wing)
        for s in [-1,1]:
            side([(2,-3),(11,-7),(10,0),(4,2)],ink)
            side([(4,-2),(10,-5),(8,0),(5,0)],eye,None)
            side([(3,-6),(11,-10),(2,-4)],light,None)
        oval(-8,0,16,9,dark)
        oval(-7,0,14,5,light)
        for s in [-1,1]:
            oval(s*4-1,2,2,1,ink)
            side([(3,6),(6,5),(4,9)],'#fff7db',None)
        if frame==2:
            oval(-5,5,10,6,'#ff4615')
            oval(-3,6,6,4,'#ffff96',None)
        if frame==3:
            d.line((x-6,y-8,x+6,y+5),'white',2)
            d.line((x+4,y-7,x-4,y+3),'white',1)
    sheet.save('art/enemies/dragon%d.png'%index)

for i,p in enumerate(['941538 ec3442 ffbe56 ae2455 fffa8a','18368c 18b8cf aaffea 6745cf ffff5a',
                      '325021 68cf32 e5ff59 088d6f fff9ff','490e93 a951ee ffc0fe e02285 63fffd',
                      '3c2448 73507d ffb44f de472f 98fffb']):
    hatchling(i,p)
