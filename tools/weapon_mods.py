"""Generate the three MOD variants from the game's own pixel art and shot sounds."""
from pathlib import Path
import subprocess

import numpy as np
from PIL import Image, ImageDraw

WEAPONS = ("pistol", "shotgun", "smg", "rifle", "blade")
COLORS = ("#b883ff", "#ff6550", "#a0ffe5")
BASE_ACCENTS = ("#33f9ff", "#ffab42", "#ff257e", "#9dff68", "#33f9ff")
INK = "#10091e"
RATE = 22050


def rgb(value):
    return tuple(bytes.fromhex(value.lstrip("#")))


def tint(color, strength):
    return tuple(round(channel * strength) for channel in rgb(color))


def mod_frame(frame, weapon, aim_frame, level):
    color = COLORS[level - 1]
    metal = tint(color, .36)
    highlight = tint(color, .72)
    palette = {
        rgb(BASE_ACCENTS[weapon]): rgb(color),
        rgb("#614879"): metal,
        rgb("#b595cc"): highlight,
        rgb("#281c47"): tint(color, .19),
    }
    if weapon == 1:
        palette[rgb("#bd5b42")] = metal
        palette[rgb("#ff693f")] = rgb(color)
    if weapon == 4:
        palette[rgb("#ff257e")] = rgb(color)
    frame.putdata([palette.get(pixel[:3], pixel[:3]) + (pixel[3],)
                   for pixel in frame.getdata()])
    d = ImageDraw.Draw(frame)
    if weapon == 4:
        # Reinforced guard, then edge studs and a luminous groove.
        d.line((56, 83, 93, 59), fill=INK, width=9)
        d.line((57, 83, 93, 60), fill=highlight, width=5)
        for j in range(level):
            x, y = 57 + 6*j, 50 + 7*j
            d.rectangle((x, y, x+3, y+3), fill=color, outline=INK)
        if level == 3:
            d.line((46, 25, 66, 54), fill=color, width=2)
        return
    aim = aim_frame / 7
    x = 64 + round((19, 26, 22, 24)[weapon]*(1-aim))
    y = (65, 76, 68, 74)[weapon]-round(11*aim)
    # Add physical rails and place the extra hardware below the sights.
    half_width = (14, 19, 17, 16)[weapon]
    d.polygon([(x-half_width-3, y+4), (x-half_width+3, y+1),
               (x-half_width+3, y+18), (x-half_width-3, y+15)], fill=metal, outline=INK)
    d.line((x-half_width-1, y+6, x-half_width-1, y+13), fill=color, width=2)
    if level >= 2:
        vent_width = (10, 15, 12, 12)[weapon]
        d.rounded_rectangle((x-vent_width, y+13, x+vent_width, y+22), 2, fill=INK, outline=highlight)
        for offset in range(-vent_width+3, vent_width-1, 4):
            d.line((x+offset, y+16, x+offset, y+19), fill=color)
    if level == 3:
        right = x+half_width
        d.polygon([(right-1, y+2), (right+6, y+3), (right+6, y+19),
                   (right-1, y+22)], fill=metal, outline=INK)
        for j in range(3):
            d.rectangle((right+1, y+6+j*4, right+3, y+7+j*4), fill=color)


def sprites():
    for weapon, name in enumerate(WEAPONS):
        with Image.open(Path("art/weapons", name + ".png")) as image:
            base = image.convert("RGBA")
        sheet = Image.new("RGBA", (base.width, base.height*3))
        for level in range(1, 4):
            for i in range(base.width//128):
                frame = base.crop((128*i, 0, 128*(i+1), 120))
                mod_frame(frame, weapon, i, level)
                sheet.paste(frame, (128*i, 120*(level-1)))
        sheet.save(Path("art/weapons", name+"_mod.png"), optimize=True)


def audio():
    for weapon in range(len(WEAPONS)):
        base = subprocess.check_output([
            "ffmpeg", "-v", "error", "-i", f"sound/{weapon}.ogg",
            "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-"
        ])
        shot = np.frombuffer(base, dtype="<f4")
        peak = np.abs(shot).max()
        for level in range(1, 4):
            duration = (.14, .22, .27)[level-1]
            t = np.arange(round(RATE*duration))/RATE
            start_freq = ((320, 215, 445, 265, 550)[weapon])*(1+.22*level)
            phase = 2*np.pi*(start_freq*t*.48 + start_freq*.52*(1-np.exp(-38*t))/38)
            harmonic = np.sin(phase) + (.18+.11*level)*np.sin(2.03*phase)
            if level == 3:
                harmonic += .27*np.sin(3.01*phase+1.1*np.sin(phase))
            shape = np.minimum(1, t/.003)*np.exp(-t/(.024+.014*level))
            result = np.zeros(max(len(t), len(shot)))
            result[:len(shot)] = shot
            wet = np.tanh(1.25*harmonic)*shape
            result[:len(t)] += wet*peak*(.43+.09*level)
            result *= min(1.0, max(.3,peak*1.09)/np.abs(result).max())
            subprocess.run([
                "ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE),
                "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
                f"sound/mod_{weapon}_{level}.ogg"
            ], input=result.astype("<f4").tobytes(), check=True)


if __name__ == "__main__":
    sprites()
    audio()
