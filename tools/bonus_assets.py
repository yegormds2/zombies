"""Generate the bonus sprites and bass blast offline."""
from math import sin, pi, exp, tanh
import subprocess
from array import array
from PIL import Image, ImageDraw

ink = '#100822'
pink = '#ff367e'
mint = '#68ffe0'
gold = '#ffbc56'
purple = '#783fbd'
speaker = Image.new('RGBA', (64, 64))
d = ImageDraw.Draw(speaker)
d.polygon([(7, 9), (21, 2), (60, 10), (60, 53), (48, 63), (7, 54)], fill=ink)
d.polygon([(8, 11), (22, 4), (58, 11), (47, 17)], fill=purple)
d.polygon([(47, 17), (58, 11), (58, 52), (47, 61)], fill='#382463')
d.polygon([(8, 11), (47, 17), (47, 61), (8, 53)], fill='#281744', outline=mint)
for y, r in [(24, 7), (43, 12)]:
    for size, color in [(r, pink), (r-2, ink), (r-4, purple), (max(2, r-8), mint)]:
        d.ellipse((27-size, y-size, 27+size, y+size), fill=color)
for x in range(51, 57, 2):
    d.line((x, 24, x, 38), fill=gold)
speaker.save('art/bonus_speaker.png', optimize=True)

runner = Image.new('RGBA', (48*3, 64))
for frame in range(3):
    image = Image.new('RGBA', (48, 64))
    d = ImageDraw.Draw(image)
    step = [-7, 7, 1][frame]
    for side in [-1, 1]:
        x = 24+side*6
        foot = x+side*step
        d.line((x, 41, foot, 58), fill=ink, width=11)
        d.line((x, 41, foot, 57), fill='#293072', width=7)
        d.line((foot-3, 59, foot+5, 59), fill=mint, width=5)
        hand = (24+side*(18 if frame==2 else 14), 27+side*step)
        d.line([(24+side*7, 27), hand], fill=ink, width=10)
        d.line([(24+side*7, 27), hand], fill=gold, width=6)
        d.ellipse((hand[0]-4, hand[1]-4, hand[0]+4, hand[1]+4), fill=pink)
    d.polygon([(14, 24), (34, 24), (38, 44), (12, 45)], fill=gold, outline=ink, width=2)
    d.polygon([(23, 25), (28, 27), (23, 42), (19, 39)], fill=pink)
    d.ellipse((14, 7, 34, 27), fill='#ff936c', outline=ink, width=2)
    d.polygon([(13, 15), (17, 4), (21, 7), (24, 2), (29, 8), (33, 5), (36, 14)], fill=mint, outline=ink)
    d.rectangle((16, 15, 32, 19), fill=ink)
    d.line((18, 16, 22, 16), fill=pink, width=2)
    d.line((27, 16, 31, 16), fill=pink, width=2)
    d.rectangle((21, 22, 28, 23), fill='#fff2cb')
    runner.paste(image, (frame*48, 0))
runner.save('art/bonus_rush.png', optimize=True)

rate = 22050
samples = array('h')
for i in range(int(rate*.68)):
    t = i/rate
    phase = 2*pi*(43*t+72*(1-exp(-31*t))/31)
    thump = tanh(1.75*sin(phase)+.41*sin(2*phase))*exp(-6*t)
    crack = sin(2*pi*(180*t+130*(1-exp(-33*t))/33))*exp(-29*t)
    samples.append(int(26000*(.78*thump+.22*crack)*min(1,t/.003,(.68-t)/.07)))
subprocess.run(['ffmpeg','-loglevel','error','-y','-f','s16le','-ar',str(rate),'-ac','1',
                '-i','-','-c:a','libvorbis','-q:a','4','sound/bass_blast.ogg'],
               input=samples.tobytes(),check=True)
