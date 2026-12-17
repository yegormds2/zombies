"""Pixel actors, hologram reels and props for the fifteenth wave."""
from PIL import Image, ImageDraw
from math import sin,cos,pi
from random import Random

ink='#100e24'
aqua='#63ffe9'
sun='#ffd87e'
def sheet(w,h,count,name,paint):
    out=Image.new('RGBA',(w*count,h))
    for i in range(count):
        frame=Image.new('RGBA',(w,h))
        paint(ImageDraw.Draw(frame),i)
        out.paste(frame,(i*w,0))
    out.save('art/'+name+'.png')

def host(d,i):
    # The Switchman, a silver-haired train dispatcher in a saffron flight coat.
    r=d.rectangle
    p=d.polygon
    d.rounded_rectangle((14,2,81,86),16,'#291934',aqua,2)
    d.rounded_rectangle((19,6,76,77),12,'#784049',ink,2)
    for x in range(26,75,10):
        d.line((x,10,x,64),'#56273a',2)
    for x in [8,68]:
        r((x,49,x+19,79),'#482438',ink,2)
        r((x,51,x+19,55),'#bc7054')
        r((x+3,80,x+15,85),ink)
    p([(26,64),(31,36),(43,30),(57,30),(65,36),(71,64)],'#c6531d',ink)
    r((43,31,53,60),'#24243e')
    r((46,42,49,53),aqua)
    for s in [-1,1]:
        def side(points,col):p([(48+s*x,y) for x,y in points],col,ink)
        side([(7,31),(16,34),(28,48),(22,55),(13,46),(12,59),(5,57)],'#fe9627')
        side([(4,42),(11,28),(17,32),(7,47)],sun)
        side([(3,57),(19,58),(20,66),(15,87),(6,87),(5,69),(0,65)],ink)
        side([(6,61),(17,60),(13,80),(8,80)],'#344465')
        side([(6,83),(16,83),(22,91),(6,92)],'#162138')
        side([(5,86),(19,86),(20,89),(6,89)],aqua)
        side([(17,46),(28,45),(32,41),(33,50),(21,54)],'#e2a477')
    r((38,15,57,33),'#b97258',ink)
    r((41,19,54,30),'#e4a26c')
    p([(36,25),(33,14),(39,15),(37,8),(45,10),(52,4),(62,6),(57,11),(62,13),(56,20),(43,16),(40,26)],'#e3edff',ink)
    p([(42,13),(53,6),(59,6),(51,13)],'white')
    r((39,20,46,23),'#125377')
    r((40,20,45,21),aqua)
    r((51,20,55,21),ink)
    r((52,22,53,23),'white' if i!=3 else '#bc7856')
    p([(39,27),(47,25),(56,27),(60,25),(56,31),(48,28),(40,31),(36,26)],'#f1ebda')
    r((45,30,51,30+i%3),ink)
    r((44,34,52,35),'#f8f1db')

def marshal(d,i):
    # Faceless brass automaton with a split crimson coat and electric core.
    r=d.rectangle
    p=d.polygon
    p([(22,31),(43,31),(57,82),(35,72),(31,53),(26,73),(6,83)],'#82233d',ink)
    for s in [-1,1]:
        def side(points,c):p([(32+s*x,y) for x,y in points],c,ink)
        step=(6 if i==2 else 4) if (i==0 and s==-1) or (i in (1,2) and s==1) else 0
        if i==2 and s==1:step=15
        side([(1,50),(11,51),(14,67-step),(11,86-step),(5,86-step),(4,67-step)],'#16273c')
        side([(4,64-step),(15,61-step),(14,72-step),(6,74-step)],'#bf7e44')
        side([(3,83-step),(14,82-step),(20,91-step),(3,92-step)],ink)
        side([(4,87-step),(16,87-step),(18,90-step),(4,90-step)],aqua)
        side([(0,28),(14,21),(23,27),(14,41),(9,55),(0,57)],'#374461')
        side([(3,29),(20,20),(17,33),(5,40)],'#df3e43')
        side([(13,23),(24,25),(28,32),(18,35)],sun)
        side([(16,35),(23,33),(27,50),(19,59),(14,54),(20,47)],'#ac633c')
        side([(3,49),(13,46),(12,51),(3,54)],sun)
    r((25,8,39,25),ink)
    p([(23,11),(26,4),(38,4),(42,10),(39,21),(32,27),(24,20)],'#ce7336',ink)
    p([(26,6),(37,5),(39,10),(25,10)],sun)
    p([(24,11),(41,10),(38,18),(32,22),(25,18)],ink)
    r((28,13,37,15),aqua)
    r((32,10,33,19),'white')
    r((31,1,33,8),'#f4444d')
    p([(32,31),(39,38),(32,48),(25,38)],ink)
    p([(32,33),(36,38),(32,44),(28,38)],aqua)
    if i==2:
        r((16,37,30,45),ink)
        r((19,39,25,43),sun)
    if i==3:
        for y in [12,28,31,57,78]:
            r((8,y,55,y+1),'#feffd6')

def reel(d,i,kind):
    r,p,l,o=d.rectangle,d.polygon,d.line,d.ellipse
    rng=Random(14+kind)
    peace=kind==0
    sky,land=[('#65cfff','#78b653'),('#e57941','#512843'),('#b4bacc','#414d65')][kind]
    r((0,0,159,79),sky)
    o((115,5,136,26),'#fff5a9')
    for x in [15,76,128]:
        r((x+i,15,x+15+i,17),'#fff2dc')
    for x in range(-15,168,22):
        p([(x-15,52),(x+10,rng.randint(20,41)),(x+34,55)],'#4c9591' if peace else '#645173')
    r((0,48,159,80),land)
    if peace:
        r((5,42,46,58),'#ffeeaa')
        p([(1,43),(26,23),(51,43)],'#d14848')
        r((21,45,29,58),'#ab4839')
        r((8,45,16,52),'#51acde')
        o((119,55,174,70),'#69dfe9')
        for x in [50,107,144]:
            r((x,36,x+4,56),'#984333')
            o((x-8,24,x+12,45),'#247954')
            o((x-6,23,x+10,36),'#8ee36a')
        for x,y,c in [(67,45,'#dc3147'),(85,42,'#234673'),(76,52,'#f79c23')]:
            o((x-3,y-5,x+3,y+1),'#803e31')
            r((x-3,y+1,x+3,61),c)
            l((x-6,y+5,x+6,y+9),c,3)
            for s in [-2,2]:l((x+s,60,x+s,65),ink,2)
        x=90+round(4*sin(i*pi/3))
        l((86,47,x,10),'white')
        p([(x,4),(x+5,10),(x,18),(x-5,10)],'#ff325e')
        for j in range(65):
            x,y=rng.randrange(160),rng.randrange(66,80)
            r((x,y,x+1,y+1),rng.choice(['#fba8d5',sun,'white']))
    else:
        for x in range(1,160,17):
            y=rng.randrange(20,50)
            r((x,y,x+12,50),'#36273b')
            for k in range(y+2,49,4):r((x+2,k,x+4,k+1),sun)
        for j in range(3):
            x=22+j*47
            for n in range(7):
                z=(n+i+j*2)%7
                o((x+z*2-6,37-z*5,x+z*2+6,52-z*5),'#403542')
            p([(x-9,54),(x+3,27+(i+j)%4*4),(x+9,54)],'#ff6129')
            o((x-4,45,x+3,54),'#ffda63')
        for x in [8+i,112-i]:
            r((x,59,x+37,69),ink)
            r((x+9,54,x+27,63),'#435041',ink)
            l((x+22,55,x+47,49),ink,3)
            for k in range(5):o((x+k*7,64,x+k*7+5,69),'#79665c')
        for n in range(4):
            x=(i*19+n*39)%176
            l((x,12+n*10,x+13,9+n*10),'#fff5ad',2)
    for y in range(0,80,4):l((0,y,159,y),'#183452')

def screen(d,i):
    r=d.rectangle
    rng=Random(25)
    r((0,0,239,131),'#06182a')
    r((0,0,239,10),'#255073')
    r((0,11,30,131),'#102e48')
    for x in [5,11,17]:r((x,4,x+2,6),sun)
    for y in range(16,130,6):
        r((4,y,rng.randint(10,26),y+1),'#5998a8')
        x=36+rng.randrange(6)*4
        for j in range(rng.randrange(4,12)):
            w=rng.randint(4,14)
            r((x,y,x+w,y+1),rng.choice(['#41879a','#82476c','#476bae','#875537']))
            x+=w+3
    r((202,13,236,129),'#122238')
    for j in range(30):
        r((206,16+j*3,206+rng.randrange(5,30),16+j*3),'#38768c')

def bug(d,i):
    for j in range(3):
        y=6+j*4
        d.line((2,y+i*2,17,y+(1-i)*2),sun,2)
    d.ellipse((4,3,15,17),'#ff2750',ink,2)
    d.rectangle((6,1,13,6),ink)
    for x in [7,11]:d.rectangle((x,3,x+1,4),'white')
    d.line((10,8,10,16),ink)

def launcher(d,i):
    p,r=d.polygon,d.rectangle
    p([(4,25),(27,12),(50,13),(114,48),(128,70),(128,95),(43,95),(23,62)],'#32465a',ink)
    for x in [17,39,58]:
        p([(x,25+x//3),(x+18,17+x//3),(x+25,23+x//3),(x+7,34+x//3)],'#cf8747')
    d.ellipse((32,39,115,119),ink)
    d.ellipse((39,46,108,111),'#527269')
    d.ellipse((46,53,101,105),'#101b2b')
    d.ellipse((50,58,97,103),'#f26532')
    for x in range(59,90,6):r((x,66,x+2,85),sun)
    r((25,3,44,28),ink)
    r((28,6,41,22),'#186955')
    r((34,8,35,20),aqua)
    r((29,14,40,15),aqua)
    r((99,46,125,55),ink)
    r((102,48,120,51),aqua)

if __name__=='__main__':
    sheet(96,96,4,'switchman',host)
    sheet(64,96,4,'enemies/marshal',marshal)
    for kind,name in enumerate(['park','siege','winter']):
        sheet(160,80,6,name,lambda d,i:reel(d,i,kind))
    sheet(240,132,1,'terminal',screen)
    sheet(20,20,2,'bug',bug)
    sheet(128,96,1,'weapons/launcher',launcher)
