"""deckrows.py name...: the pictures of shots/ocean/<name>.csv in which water covers or hides something"""
import csv,sys
for n in sys.argv[1:]:
    R=list(csv.DictReader(open('E:/Godot/Projects/BigWave/shots/ocean/'+n+'.csv'))); c=0
    for r in R:
        if float(r['deck'])>-.01 or int(r['hid_low_mid'])>1 or int(r['hid_high'])>1 or int(r['hid_game'])>0:
            c+=1
            if c<26: print(n[5:],[r[k] for k in ['t','mode','speed','roll','y01','b','deck','at_x','at_z','hid_low_mid','hid_low_rail','hid_high','hid_game']])
    print(n,len(R),'pictures,',c,'with a fault')
