import sys; from PIL import Image
n = sys.argv[1]; P = 'shots/surfer/round_%s_' % n; a = Image.open(P + 'face_sun.png'); W, H = a.size; w = Image.new('RGB', (2400, 1550)); w.paste(a.crop((W // 2 - 650, 40, W // 2 + 550, 1140)), (0, 0)); w.paste(Image.open(P + 'face_back.png').crop((W // 2 - 650, 40, W // 2 + 550, 1140)), (1200, 0))
for i, m in enumerate(('sit', 'hands', 'feet')): w.paste(Image.open(P + m + '.png').resize((800, 450), Image.LANCZOS), (i * 800, 1100))
w.save('surfer/src/build/sheet.png')
