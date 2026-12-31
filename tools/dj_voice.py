"""Offline club PA announcements. The game loads the rendered Ogg files."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

lines = {
    'dj_go': 'Here we go!',
    'dj_ready': 'Get ready for the next round',
}

with TemporaryDirectory() as tmp:
    for name, text in lines.items():
        dry = Path(tmp) / 'voice.wav'
        # Keep flite's initial pause for the mic lift. Print phoneme ends
        # to allow matching mouth poses in scripts/maps/club_nova/world/dj.gd if changing voices.
        subprocess.run(['flite','-voice','rms','-psdur','-t',text,'-o',dry],check=True)
        filters = [
            'highpass=f=100',
            'equalizer=f=2700:t=q:w=1.2:g=3',
            'acompressor=threshold=0.08:ratio=3:attack=4:release=75:makeup=2',
            'aecho=0.92:0.8:56|116|184:0.20|0.12|0.065',
            'loudnorm=I=-15:TP=-1.8:LRA=6',
            'aresample=22050',
        ]
        subprocess.run(['ffmpeg','-v','error','-y','-i',dry,'-af',','.join(filters),
                        '-ac','1','-c:a','libvorbis','-q:a','5',f'sound/{name}.ogg'],check=True)
