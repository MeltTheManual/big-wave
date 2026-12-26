"""Cuts the pictures of the chapter menu from pictures of the game itself (shots/world/moods).   python ui/src/make_chapters.py"""
from PIL import Image
import os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
for n, f, box in ((1, 'dawn_drive_3_base', (330, 90, 1610, 810)), (2, 'b3_sunset_auto_46', (420, 60, 1700, 780)), (3, 'night_auto_46_base', (420, 60, 1700, 780))):
    Image.open(f'{R}/shots/world/moods/{f}.png').convert('RGB').crop(box).resize((1120, 630), Image.LANCZOS).save(f'{R}/ui/art/chapter_{n}.jpg', quality=93)
