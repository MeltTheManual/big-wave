from PIL import Image; import os
w = Image.new('RGB', (2400, 900)); x = 0
for n, b, W2 in (('ha_2.5', (.22, .02, .80, .98), 800), ('hb_2.5', (.22, .02, .80, .98), 800), ('hc_1.2', (.45, .15, .75, .55), 800)):
    p = 'shots/surfer/%s.png' % n
    if os.path.exists(p): a = Image.open(p).convert('RGB'); W, H = a.size; c = a.crop((int(W * b[0]), int(H * b[1]), int(W * b[2]), int(H * b[3]))); w.paste(c.resize((W2, c.height * W2 // c.width), Image.LANCZOS), (x, 0))
    x += W2
w.save('surfer/src/build/sheet.png')
