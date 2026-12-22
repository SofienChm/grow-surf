import sys,os,math,random,base64,subprocess,io
from PIL import Image
# Draws the stand-in art: python tool/make_art.py <output folder> [names]. Needs Chrome, Pillow, numpy.
S=sys.argv[1]; os.makedirs(S+'/art',exist_ok=True); only=set(sys.argv[2:])
G='C:/laragon/www/game/assets/images/'
OUT=S+'/art/'
NAVY='#2a2450'

# ---------- stage 3 stand-ins: python tool/make_art.py <any folder> stage3
# Plain shapes with the names from ART_REQUESTS_STAGE3.md. Never overwrites a file.
def stage3():
    from PIL import ImageDraw
    os.makedirs(G+'stage3',exist_ok=True); r=random.Random(3); W='#f6faff'
    def draw(name,w,h,paint,bg=None):
        f=G+'stage3/'+name+'.png'
        if os.path.exists(f): return
        im=Image.new('RGBA',(w,h),bg or (0,0,0,0)); paint(ImageDraw.Draw(im),w,h); im.save(f,optimize=True); print(name)
    def ridge(d,w,h,c,n,lo,hi):
        ys=[r.uniform(lo,hi)*h for _ in range(n)]; d.polygon([(0,h)]+[(i*w/n,ys[i%n]) for i in range(n+1)]+[(w,h)],fill=c); return ys
    def sky(d,w,h):
        ys=ridge(d,w,h,'#7f8ba3',14,.05,.5)
        for i,y in enumerate(ys[1:],1): d.polygon([(i*w/14,y),(i*w/14-40,y+45),(i*w/14+6,y+34),(i*w/14+40,y+45)],fill='#e3ebf6')
        x=0
        while x<w: q=min(r.randint(50,130),w-x); d.rectangle([x,h*r.uniform(.5,.72),x+q,h],fill=r.choice(['#b4c9de','#a5bdd6','#c3d5e6'])); x+=q
    def line(d,w,h):
        x=0
        while x<w: q=min(r.randint(40,100),w-x); d.rectangle([x,h*r.uniform(.12,.7),x+q,h],fill=r.choice(['#9db0c8','#8da3be','#aebfd3','#7fa3c8'])); x+=q
    def wall(c,win,cols,rows,top=W):
        def f(d,w,h):
            d.rectangle([0,0,w,h*.025],fill=top)
            for y in range(rows):
                for x in range(cols):
                    a,b=(x+.22)*w/cols,(y+.3)*h*.97/rows+h*.025
                    d.rectangle([a,b,a+w/cols*.56,b+h/rows*.5],fill=win); d.rectangle([a,b+h/rows*.5,a+w/cols*.56,b+h/rows*.56],fill=top)
        return f,c
    def shop(d,w,h):
        d.rectangle([0,0,w,30],fill='#2f9c94')
        for x in (70,300,530): d.rectangle([x,90,x+150,200],fill='#5f86a6')
        d.rectangle([60,310,500,470],fill='#5f86a6'); d.rectangle([570,300,690,512],fill='#2f7f78')
        for i in range(10): d.rectangle([40+i*48,262,88+i*48,310],fill='#e2574c' if i%2 else W)
    def house(c,roof,door):
        def f(d,w,h):
            d.polygon([(w*.08,h*.3),(w*.7,h*.3),(w*.7,h),(w*.08,h*.95)],fill=c); d.polygon([(w*.7,h*.3),(w*.95,h*.26),(w*.95,h*.9),(w*.7,h)],fill=roof)
            d.polygon([(w*.04,h*.32),(w*.28,h*.12),(w*.98,h*.12),(w*.98,h*.28),(w*.72,h*.34)],fill=W)
            for x in (.15,.34,.53): d.rectangle([w*x,h*.42,w*(x+.11),h*.56],fill='#dff0fb')
            d.rectangle([w*.34,h*.68,w*.47,h*.97],fill=door)
        return f
    def station(d,w,h):
        d.polygon([(40,h*.4),(w/2,h*.14),(w-40,h*.4),(w-40,h),(40,h)],fill='#a9713f'); d.rectangle([w*.42,0,w*.58,h*.25],fill='#8f5c31')
        d.line([(16,h*.42),(w/2,h*.14),(w-16,h*.42)],fill='#c8453c',width=34); d.line([(16,h*.39),(w/2,h*.11),(w-16,h*.39)],fill=W,width=20)
        d.rectangle([w*.24,h*.38,w*.76,h*.52],fill='#e0b77a')
        for x in (.12,.3,.6,.78): d.rectangle([w*x,h*.62,w*(x+.1),h*.85],fill='#5d4630')
    def tree(d,w,h):
        d.rectangle([w*.45,h*.6,w*.55,h],fill='#b9713a')
        for x,y,q in((.28,.5,.2),(.72,.5,.2),(.5,.5,.24)): d.ellipse([w*(x-q),h*(y-q*.8),w*(x+q),h*(y+q*.8)],fill='#6f9a3c')
        for x,y,q in((.27,.42,.21),(.73,.42,.21),(.5,.28,.26),(.5,.46,.2)): d.ellipse([w*(x-q),h*(y-q*.8),w*(x+q),h*(y+q*.8)],fill=r.choice([W,'#e6eef9','#eff5fd']))
    def rock(d,w,h):
        d.polygon([(0,h),(w*.1,h*.45),(w*.4,h*.05),(w*.75,h*.15),(w,h*.7),(w*.95,h)],fill='#4b5262'); d.polygon([(w*.75,h*.15),(w,h*.7),(w*.95,h),(w*.6,h)],fill='#363c4a')
        d.polygon([(w*.15,h*.4),(w*.4,h*.05),(w*.75,h*.15),(w*.82,h*.32),(w*.5,h*.28),(w*.3,h*.42)],fill=W)
    def car(d,w,h):
        d.rounded_rectangle([w*.04,h*.42,w*.96,h*.86],40,fill='#d8322c'); d.polygon([(w*.2,h*.45),(w*.28,h*.16),(w*.72,h*.16),(w*.8,h*.45)],fill='#3a4152')
        d.rounded_rectangle([w*.24,h*.04,w*.76,h*.22],24,fill=W); d.rounded_rectangle([w*.08,h*.38,w*.92,h*.5],20,fill=W); d.ellipse([-w*.05,h*.74,w*1.05,h*1.2],fill=W)
    def bus(d,w,h):
        d.rounded_rectangle([w*.06,h*.12,w*.94,h*.94],36,fill='#2b4c9c'); d.rectangle([w*.06,h*.6,w*.94,h*.68],fill=W)
        d.rectangle([w*.14,h*.24,w*.86,h*.54],fill='#2a3347'); d.rounded_rectangle([w*.04,0,w*.96,h*.17],30,fill=W)
        for x in (.14,.68): d.rectangle([w*x,h*.9,w*(x+.18),h],fill='#232838')
    def ice(d,w,h):
        x=0
        while x<w: q=r.randint(40,110); d.rectangle([x,0,x+q,h],fill=r.choice(['#b9d3e8','#a3c0da','#cfe3f2','#90aecb'])); x+=q
        for _ in range(9): x,y=r.uniform(0,w),r.uniform(0,h); d.rectangle([x,y,x+r.uniform(50,150),y+9],fill=W)
    def lamp(d,w,h):
        d.rectangle([60,60,80,h],fill='#3b4256'); d.rectangle([60,50,190,68],fill='#3b4256'); d.ellipse([160,62,220,112],fill='#ffd978'); d.rectangle([60,40,190,52],fill=W)
    def over(d,w,h):
        d.rectangle([0,0,w,14],fill='#59617a'); d.rectangle([0,60,w,h*.45],fill='#8e98ab')
        for x in (.1,.45,.8): d.rectangle([w*x,h*.4,w*(x+.1),h],fill='#aab3c4')
        d.rectangle([0,52,w,64],fill=W)
    draw('bg_stage3_sky_mountains',2048,512,sky); draw('bg_stage3_skyline',2048,512,line)
    for n,w,h,(f,c) in (('facade_glass',512,1280,wall('#b9c6d6','#3f8fd0',5,16)),('facade_brick',512,768,wall('#d9664f','#6b4a52',4,5)),('facade_pink',512,768,wall('#f0a3ad','#3d9c9a',4,5))): draw(n,w,h,f,c)
    draw('facade_shop',768,512,shop,'#f2c14b'); draw('ice_wall',512,768,ice); draw('overpass',1024,320,over,'#6b7489')
    draw('house_station',768,640,station); draw('house_blue',640,640,house('#6fb1e0','#4f8dbd','#f4f7fb')); draw('house_teal',640,640,house('#48b3a4','#34897e','#e98a3c'))
    draw('tree_round',512,512,tree); draw('rock_snow',512,400,rock); draw('car_buried',640,448,car); draw('bus',768,640,bus); draw('street_lamp',256,768,lamp)
if 'stage3' in only: stage3(); sys.exit()

# ---------- stage 4 stand-ins: python tool/make_art.py <any folder> stage4
# Plain shapes with the names from STAGE4_VOLCANO_VALLEY.md, part B. Never
# overwrites a file, so the user's art (made by tool/cut_stage4.py) stays.
def stage4():
    from PIL import ImageDraw
    os.makedirs(G+'stage4',exist_ok=True); r=random.Random(4); W='#f6faff'; ROCK='#3d3a42'; DARK='#2a272e'; LAVA='#ff7a1a'
    def draw(name,w,h,paint,bg=None):
        f=G+'stage4/'+name+'.png'
        if os.path.exists(f): return
        im=Image.new('RGBA',(w,h),bg or (0,0,0,0)); paint(ImageDraw.Draw(im),w,h); im.save(f,optimize=True); print(name)
    def cone(d,x,base,w,h,snow=True):
        d.polygon([(x-w/2,base),(x-w*.09,base-h),(x+w*.09,base-h),(x+w/2,base)],fill=ROCK)
        d.polygon([(x,base-h),(x+w*.09,base-h),(x+w/2,base),(x+w*.12,base)],fill=DARK)
        if snow: d.polygon([(x-w*.36,base-h*.28),(x-w*.2,base-h*.6),(x-w*.12,base-h*.34),(x-w*.02,base-h*.5),(x+w*.06,base-h*.3),(x+w*.3,base-h*.3),(x+w*.42,base-h*.16),(x-w*.44,base-h*.12)],fill=W)
        d.polygon([(x-w*.09,base-h),(x+w*.09,base-h),(x+w*.05,base-h*.9),(x-w*.05,base-h*.9)],fill=LAVA)
        d.line([(x+w*.03,base-h*.92),(x+w*.1,base-h*.6),(x+w*.06,base-h*.45)],fill=LAVA,width=max(3,int(w*.025)))
    def volcanoes(d,w,h):
        for i in range(9): x=i*w/8+r.uniform(-40,40); q=r.uniform(.35,.6); d.polygon([(x-260,h),(x,h*(1-q)),(x+260,h)],fill=r.choice(['#7f8aa0','#8b96ab','#737f96']))
        for x,q in ((w*.3,.85),(w*.72,.7)):
            cone(d,x,h,w*.32,h*q)
            for k in range(5): d.ellipse([x-30-k*14,h*(1-q)-60-k*38,x+30+k*14,h*(1-q)-10-k*30],fill=(150,150,160,max(40,200-k*40)))
    def woods(d,w,h):
        d.rectangle([0,h*.6,w,h],fill='#e9eef4')
        x=0
        while x<w:
            q=r.uniform(.2,.55); d.rectangle([x+8,h*(1-q*.6),x+12,h],fill='#e6e6e6'); d.ellipse([x,h*(1-q),x+20,h*(1-q*.45)],fill=r.choice(['#b6c98a','#c4d39a','#a9bf7c'])); x+=r.randint(10,24)
    def vol(d,w,h): cone(d,w/2,h*.97,w*.86,h*.8)
    def basalt(d,w,h):
        for x,q,c in ((.2,.55,'#45424b'),(.5,.85,'#3a3740'),(.78,.68,'#4d4a54')):
            d.polygon([(w*(x-.15),h),(w*(x-.15),h*(1-q)+20),(w*x,h*(1-q)),(w*(x+.15),h*(1-q)+20),(w*(x+.15),h)],fill=c)
            d.polygon([(w*(x-.15),h*(1-q)+20),(w*x,h*(1-q)),(w*(x+.15),h*(1-q)+20),(w*x,h*(1-q)+40)],fill=W)
    def column(d,w,h):
        d.polygon([(w*.18,h),(w*.24,h*.1),(w*.5,h*.03),(w*.76,h*.1),(w*.82,h)],fill='#2b272c')
        for k in range(7): y=h*(.15+k*.11); d.line([(w*r.uniform(.3,.45),y),(w*r.uniform(.5,.7),y+h*.08)],fill=r.choice([LAVA,'#ffc23d']),width=10)
        d.ellipse([w*.3,h*.02,w*.7,h*.12],fill='#ffb03a'); d.ellipse([w*.05,h*.9,w*.95,h*1.05],fill=W)
    def moss(d,w,h):
        for x,y,q in ((.3,.62,.28),(.68,.6,.3),(.5,.42,.3)):
            d.ellipse([w*(x-q),h*(y-q),w*(x+q),h*(y+q*.9)],fill='#7a7d84'); d.ellipse([w*(x-q*.9),h*(y-q*.1),w*(x+q*.2),h*(y+q*.7)],fill='#6f9a4a'); d.chord([w*(x-q),h*(y-q),w*(x+q),h*(y+q*.2)],180,360,fill=W)
    def birch(d,w,h):
        d.rectangle([w*.46,h*.35,w*.54,h],fill='#f2f2ee')
        for k in range(8): y=h*r.uniform(.4,.95); d.rectangle([w*.46,y,w*.5,y+10],fill='#2b2b2b')
        for x,y,q in ((.5,.25,.3),(.32,.4,.2),(.68,.4,.2),(.5,.45,.22)): d.ellipse([w*(x-q),h*(y-q*.6),w*(x+q),h*(y+q*.6)],fill=r.choice(['#b9cd6a','#c9da7c','#a8c060']))
        d.chord([w*.2,h*.06,w*.8,h*.3],180,360,fill=W)
    def wall(base,accents,top):
        def f(d,w,h):
            x=0
            while x<w: q=r.randint(50,90); d.rectangle([x,0,x+q,h],fill=r.choice(base)); x+=q
            for _ in range(10): y=r.uniform(0,h); x=r.uniform(0,w); d.rectangle([x,y,x+r.uniform(40,120),y+10],fill=W)
            for _ in range(14): x=r.uniform(0,w); y=r.uniform(0,h*.6); d.line([(x,y),(x+r.uniform(-20,20),y+r.uniform(80,240))],fill=r.choice(accents),width=8)
            d.rectangle([0,0,w,h*.03],fill=top)
        return f
    def bridge(d,w,h):
        d.rectangle([0,h*.18,w,h*.34],fill='#8a5a33'); d.rectangle([0,h*.12,w,h*.18],fill=W)
        for x in range(0,w,64): d.rectangle([x,h*.18,x+6,h*.34],fill='#5e3a1e')
        d.line([(0,h*.02),(w,h*.02)],fill='#c9a46a',width=6)
        for k in range(5):
            x=w*(k+.5)/5; d.line([(x,h*.34),(x,h*.52)],fill='#3a2a1a',width=4); d.ellipse([x-34,h*.5,x+34,h*.82],fill=r.choice(['#e5402e','#f07a22'])); d.ellipse([x-18,h*.58,x+18,h*.74],fill='#ffd25e')
    def ball(d,w,h):
        d.ellipse([w*.04,h*.04,w*.96,h*.96],fill='#e9f1fa'); d.ellipse([w*.4,h*.4,w*.96,h*.96],fill='#cddbea')
        for _ in range(9): x,y=r.uniform(.2,.8)*w,r.uniform(.2,.8)*h; d.ellipse([x-22,y-16,x+22,y+16],fill=r.choice(['#5b5560','#6e4a2e']))
        d.line([(w*.25,h*.3),(w*.5,h*.22)],fill='#6e4a2e',width=14); d.line([(w*.6,h*.7),(w*.8,h*.56)],fill='#6e4a2e',width=12)
    def post(d,w,h):
        d.rectangle([w*.3,h*.06,w*.42,h],fill='#6e4a2e'); d.rectangle([w*.3,h*.06,w*.8,h*.1],fill='#6e4a2e'); d.rectangle([w*.28,h*.03,w*.44,h*.06],fill=W)
        d.line([(w*.72,h*.1),(w*.72,h*.16)],fill='#3a2a1a',width=4); d.ellipse([w*.52,h*.15,w*.92,h*.3],fill='#e5402e'); d.ellipse([w*.62,h*.19,w*.82,h*.26],fill='#ffd25e')
    def spring(d,w,h):
        d.ellipse([w*.04,h*.3,w*.96,h*.96],fill='#8a8f98'); d.ellipse([w*.1,h*.36,w*.9,h*.9],fill='#3fc4c9'); d.ellipse([w*.42,h*.48,w*.58,h*.72],fill='#9aa0aa')
        for k in range(8): a=k/8*2*math.pi; x=w*.5+math.cos(a)*w*.44; y=h*.63+math.sin(a)*h*.31; d.ellipse([x-26,y-14,x+26,y+14],fill=W)
        for k in range(4): d.ellipse([w*(.35+k*.08),h*(.05+k*.05),w*(.55+k*.06),h*(.3+k*.03)],fill=(255,255,255,120))
    draw('bg_stage4_volcanoes',2048,512,volcanoes); draw('bg_stage4_woods',2048,256,woods)
    draw('volcano_small',1024,768,vol); draw('basalt',512,512,basalt); draw('lava_column',384,640,column); draw('moss_rock',512,400,moss)
    draw('birch',448,768,birch); draw('wall_basalt',512,768,wall(['#3a3740','#45424b','#4d4a54'],[LAVA,'#2a272e'],W)); draw('wall_vines',512,768,wall(['#6f6258','#7c6e63','#665a51'],['#4f8a3a','#5f9a45','#3f7a2f'],W))
    draw('bridge_lanterns',1024,320,bridge); draw('giant_snowball',768,768,ball); draw('lantern_post',256,768,post); draw('hot_spring',768,512,spring)
if 'stage4' in only: stage4(); sys.exit()
# ---------- stage 5 stand-ins: python tool/make_art.py <any folder> stage5
# Plain shapes with the names from STAGE5_FROST_JUNCTION.md, part B. Never
# overwrites a file. The rest of stage 5 is stage 3 art.
def stage5():
    from PIL import ImageDraw
    os.makedirs(G+'stage5',exist_ok=True); r=random.Random(5); W='#f6faff'
    def draw(name,w,h,paint):
        f=G+'stage5/'+name+'.png'
        if os.path.exists(f): return
        im=Image.new('RGBA',(w,h),(0,0,0,0)); paint(ImageDraw.Draw(im),w,h); im.save(f,optimize=True); print(name)
    def tent(d,w,h):
        d.polygon([(w*.06,h*.92),(w*.5,h*.22),(w*.94,h*.92)],fill='#2f7fd6'); d.polygon([(w*.5,h*.22),(w*.94,h*.92),(w*.62,h*.92)],fill='#2563b0')
        d.polygon([(w*.4,h*.92),(w*.5,h*.5),(w*.6,h*.92)],fill='#173c6b'); d.polygon([(w*.3,h*.5),(w*.5,h*.2),(w*.7,h*.5),(w*.5,h*.36)],fill=W)
        d.ellipse([0,h*.88,w,h],fill=W)
    def fire(d,w,h):
        for k in range(7): a=k/7*math.pi; x=w*.5+math.cos(a)*w*.36; d.ellipse([x-w*.08,h*.78,x+w*.08,h*.92],fill='#7a7f88')
        d.line([(w*.2,h*.86),(w*.8,h*.7)],fill='#6e4a2e',width=int(w*.07)); d.line([(w*.2,h*.7),(w*.8,h*.86)],fill='#5a3a22',width=int(w*.07))
        d.polygon([(w*.3,h*.78),(w*.42,h*.3),(w*.5,h*.5),(w*.58,h*.18),(w*.7,h*.78)],fill='#ff7a1a'); d.polygon([(w*.4,h*.78),(w*.5,h*.45),(w*.6,h*.78)],fill='#ffd25e')
    def signal(d,w,h):
        d.rectangle([w*.46,h*.12,w*.54,h],fill='#e8e8ea'); d.rectangle([w*.42,h*.95,w*.58,h],fill='#555')
        d.line([(w*.1,h*.06),(w*.9,h*.22)],fill=W,width=int(w*.1)); d.line([(w*.1,h*.22),(w*.9,h*.06)],fill=W,width=int(w*.1))
        d.line([(w*.1,h*.06),(w*.9,h*.22)],fill='#d23a2e',width=int(w*.04)); d.line([(w*.1,h*.22),(w*.9,h*.06)],fill='#d23a2e',width=int(w*.04))
        d.rectangle([w*.12,h*.3,w*.88,h*.42],fill='#2a2a2e')
        for x in (.28,.72): d.ellipse([w*(x-.12),h*.31,w*(x+.12),h*.41],fill='#ff3b2e')
    def barrier(d,w,h):
        d.rectangle([w*.02,h*.2,w*.1,h],fill='#555a62'); d.rectangle([w*.0,h*.55,w*.12,h*.8],fill='#3a3d44')
        n=10
        for k in range(n): d.rectangle([w*(.1+k*.09),h*.3,w*(.1+(k+1)*.09),h*.5],fill='#d23a2e' if k%2==0 else W)
    def cabin(d,w,h):
        d.rectangle([w*.1,h*.45,w*.9,h*.95],fill='#8a5a33')
        for y in range(int(h*.47),int(h*.95),22): d.line([(w*.1,y),(w*.9,y)],fill='#6e4524',width=4)
        d.polygon([(w*.02,h*.47),(w*.5,h*.1),(w*.98,h*.47)],fill='#4a3a36'); d.polygon([(w*.06,h*.42),(w*.5,h*.08),(w*.94,h*.42),(w*.5,h*.2)],fill=W)
        d.rectangle([w*.42,h*.65,w*.58,h*.95],fill='#3a2614')
        for x in (.2,.66): d.rectangle([w*x,h*.58,w*(x+.14),h*.74],fill='#ffd98a')
        d.rectangle([w*.05,h*.92,w*.95,h],fill=W)
    draw('tent',768,640,tent); draw('bonfire',512,512,fire); draw('crossing_signal',384,1024,signal)
    draw('crossing_barrier',1024,256,barrier); draw('cabin',1024,768,cabin)
    def flat(base,trim):
        def f(d,w,h):
            d.rectangle([0,0,w,h],fill=base); d.rectangle([0,0,w,h*.03],fill=W)
            for row in range(6):
                y=h*(.08+row*.15)
                for col in range(3):
                    x=w*(.1+col*.3); d.rectangle([x,y,x+w*.2,y+h*.09],fill='#3a3f4a'); d.rectangle([x-6,y+h*.09,x+w*.2+6,y+h*.1],fill=trim)
                d.rectangle([w*.05,y+h*.105,w*.95,y+h*.115],fill=trim)
        return f
    def vehicle(body,length,high):
        def f(d,w,h):
            d.polygon([(w*.05,h*(1-high)),(w*.05+w*length,h*(1-high)),(w*.95,h*(1-high)+h*.08),(w*.95,h*.82),(w*.05,h*.82)],fill=body)
            d.rectangle([w*.12,h*(1-high)+h*.08,w*.12+w*length*.8,h*(1-high)+h*.22],fill='#2e3440')
            d.rectangle([w*.05,h*(1-high)-h*.04,w*.05+w*length,h*(1-high)+h*.02],fill=W)
            for x in (.22,.78): d.ellipse([w*x-w*.08,h*.74,w*x+w*.08,h*.94],fill='#222')
        return f
    def light(d,w,h):
        d.rectangle([w*.45,h*.3,w*.55,h],fill='#6b7078'); d.rectangle([w*.3,h*.04,w*.7,h*.34],fill='#2a2d33')
        for k,c in enumerate(['#e5402e','#f2b92e','#3cbf5a']): d.ellipse([w*.38,h*(.06+k*.09),w*.62,h*(.13+k*.09)],fill=c)
        d.rectangle([w*.28,h*.02,w*.72,h*.05],fill=W)
    draw('facade_apartment_salmon',512,768,flat('#d9826b','#b9604c')); draw('facade_apartment_green',512,768,flat('#7fae7c','#5d8a5a'))
    draw('facade_apartment_grey',512,768,flat('#a7abb3','#82868e')); draw('traffic_light',256,768,light)
    draw('van',768,512,vehicle('#5a7fc8',.9,.62)); draw('sedan',768,512,vehicle('#8a7aa8',.7,.45))
    draw('suv',768,512,vehicle('#3f8f6a',.8,.55)); draw('city_bus',1024,512,vehicle('#6fae94',.9,.7))
if 'stage5' in only: stage5(); sys.exit()
def b64(im):
    b=io.BytesIO(); im.save(b,'PNG'); return 'data:image/png;base64,'+base64.b64encode(b.getvalue()).decode()
def pts(p): return ' '.join(f'{x:.1f},{y:.1f}' for x,y in p)
def poly(p,fill,stroke=None,w=0): return f'<polygon points="{pts(p)}" fill="{fill}" stroke="{stroke or fill}" stroke-width="{w or 1}" stroke-linejoin="round"/>'
def path(d,fill='none',stroke='none',w=0,extra=''): return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'
def lg(id,stops,x1=0,y1=0,x2=0,y2=1): return f'<linearGradient id="{id}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">'+''.join(f'<stop offset="{o}" stop-color="{c}"/>' for o,c in stops)+'</linearGradient>'
SNOW=lg('snow',[(0,'#ffffff'),(.6,'#eaf3ff'),(1,'#bcd3f3')])
def render(name,w,h,body,defs=''):
    if only and name.split('/')[-1] not in only: return
    html=f'<!DOCTYPE html><body style="margin:0;overflow:hidden"><svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{SNOW}{defs}</defs>{body}</svg>'
    n=name.replace('/','_'); f=OUT+n+'.html'; open(f,'w',encoding='utf8').write(html)
    png=OUT+n+'.png'
    if os.path.exists(png): os.remove(png)
    subprocess.run(['C:/Program Files/Google/Chrome/Application/chrome.exe','--headless=new','--disable-gpu','--hide-scrollbars','--user-data-dir='+S+'/chrome','--default-background-color=00000000','--force-device-scale-factor=1',f'--window-size={w},{h+200}','--screenshot='+png,'file:///'+f],capture_output=True,timeout=60)
    Image.open(png).crop((0,0,w,h)).save(png); print(name)

# ---------- horizon
def cloud(cx,cy,s,seed,flip=1):
    r=random.Random(seed); o=''
    blobs=[]
    for i in range(14):
        t=i/13; x=cx+flip*(t-.45)*400*s; rad=(math.sin(math.pi*(t*.82+.12))**1.5*84+14)*s*(.72+r.random()*.5)
        blobs.append((x,cy-rad*.5+t*40*s,rad))
    for i in range(60):
        t=i/59; blobs.append((cx+flip*(.35+t*.75)*420*s,cy+(22+62*t**1.5)*s,(30*(1-t)**1.2+1.5)*s))
    for x,y,q in blobs: o+=f'<circle cx="{x:.0f}" cy="{y+14*s:.0f}" r="{q:.0f}" fill="#b9c9ee"/>'
    for x,y,q in blobs: o+=f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{q:.0f}" fill="#e9eefc"/>'
    for x,y,q in blobs: o+=f'<circle cx="{x-q*.12:.0f}" cy="{y-q*.2:.0f}" r="{q*.78:.0f}" fill="#fffdfb"/>'
    return f'<g filter="url(#soft)" opacity=".93">{o}</g>'
def star(x,y,r,c='#fff6bd'):
    k=r*.13; p=[]
    for i in range(8):
        a=i*math.pi/4; q=r if i%2==0 else k*1.4; p.append((x+q*math.sin(a),y-q*math.cos(a)))
    return poly(p,c)
def peak(x,base,w,h,light,dark,snow,r):
    top=(x,base-h); o=poly([(x-w/2,base),top,(x+w/2,base)],dark)
    o+=poly([(x-w/2,base),top,(x+w*.06,base-h*.55),(x-w*.04,base-h*.3),(x+w*.05,base)],light)
    a=.42
    o+=poly([top,(x-w/2*a,base-h*(1-a)),(x-w*.12,base-h*.7),(x-w*.05,base-h*.5),(x+w*.03,base-h*.68),(x+w*.1,base-h*.56),(x+w/2*a,base-h*(1-a))],snow)
    return o
def arch():
    r=random.Random(8); n=13; cx,base=1024,1010; O=[];I=[]
    for i in range(n+1):
        a=math.pi*(1-i/n); j=r.uniform(.94,1.07)
        bump=1.0+(0.10 if i in(9,10) else 0)
        O.append((cx+350*math.copysign(abs(math.cos(a))**.8,math.cos(a))*j,base-590*abs(math.sin(a))**.72*j*bump))
        I.append((cx+215*math.copysign(abs(math.cos(a))**.8,math.cos(a))*r.uniform(.95,1.06),base-425*abs(math.sin(a))**.72*r.uniform(.96,1.04)))
    M=[((o[0]+i[0])/2+r.uniform(-14,14),(o[1]+i[1])/2+r.uniform(-22,22)) for o,i in zip(O,I)]
    sh=['#e9fbff','#c9effb','#a9dff5','#8fcdee','#b9e8f8','#d8f6fd','#79bce4']
    out=''
    for i in range(n):
        t=i/n
        for tri,k in (((O[i],O[i+1],M[i+1]),0),((O[i],M[i+1],M[i]),1),((M[i],M[i+1],I[i+1]),3),((M[i],I[i+1],I[i]),2)):
            idx=k if r.random()<.6 else r.randrange(len(sh))
            out+=poly(tri,sh[idx],'#d9f5fd',2)
    out+=f'<polyline points="{pts(O)}" fill="none" stroke="#4f93c4" stroke-width="6" stroke-linejoin="round"/><polyline points="{pts(I)}" fill="none" stroke="#4f93c4" stroke-width="5" stroke-linejoin="round"/>'
    # snow caps
    for i in range(3,n-3):
        a,b=O[i],O[i+1]; d=26
        out+=path(f'M{a[0]-8},{a[1]+4} Q{(a[0]+b[0])/2},{(a[1]+b[1])/2-22} {b[0]+8},{b[1]+4} Q{(a[0]*.3+b[0]*.7)},{(a[1]*.3+b[1]*.7)+d+14} {(a[0]+b[0])/2},{(a[1]+b[1])/2+d} T{a[0]-8},{a[1]+4}Z','#ffffff')
    return out
def lighthouse(x,b,s):
    o=f'<g transform="translate({x},{b}) scale({s})">'
    o+='<clipPath id="lh%d"><polygon points="-30,0 -19,-150 19,-150 30,0"/></clipPath>'%x
    o+='<g clip-path="url(#lh%d)"><rect x="-40" y="-160" width="80" height="170" fill="#f4f1f4"/>'%x
    for y in(-150,-90,-30): o+=f'<rect x="-40" y="{y}" width="80" height="30" fill="#d9535c"/>'
    o+='<rect x="6" y="-160" width="40" height="170" fill="#3b4a8a" opacity=".2"/></g>'
    o+=poly([(-30,0),(-19,-150),(19,-150),(30,0)],'none','#4a4d7e',3)
    o+='<rect x="-25" y="-158" width="50" height="9" rx="3" fill="#8e3d4e"/><rect x="-13" y="-184" width="26" height="26" fill="#ffe89a" stroke="#4a4d7e" stroke-width="3"/>'
    o+=path('M-19,-184 L0,-208 L19,-184Z','#d9535c','#4a4d7e',3)+'</g>'
    return o
def rockwall(side):
    # blocks: (x,y,w,h) tops, mirrored for side=1
    o=''
    for x,y,w,h,c in[(330,560,250,460,0),(-60,390,420,640,1),(500,730,150,300,1),(170,760,350,270,2)]:
        L='#c19a78';Mi='#a17a5f';D='#7b5a4d'
        p=[(x,y+50),(x+w*.12,y+8),(x+w*.8,y),(x+w,y+60),(x+w*1.04,y+h),(x-w*.05,y+h)]
        o+=poly(p,Mi)
        o+=poly([(x,y+50),(x+w*.12,y+8),(x+w*.42,y+10),(x+w*.36,y+h),(x-w*.05,y+h)],L)
        o+=poly([(x+w*.75,y),(x+w,y+60),(x+w*1.04,y+h),(x+w*.68,y+h),(x+w*.7,y+170)],D)
        for k in(.33,.62): o+=path(f'M{x-4},{y+h*k} L{x+w*.3},{y+h*k+18} L{x+w*.55},{y+h*k-6} L{x+w},{y+h*k+20}','none','#6b4b46',4)
        o+=path(f'M{x+w*.36},{y+90} l-14,90 l16,70 l-10,120','none','#6b4b46',4)
        o+=poly(p,'none','#57405a',5)
        o+=path(f'M{x-18},{y+62} C{x-22},{y+26} {x+w*.02},{y-6} {x+w*.2},{y-16} C{x+w*.4},{y-30} {x+w*.6},{y-12} {x+w*.8},{y-20} C{x+w*.96},{y-14} {x+w+18},{y+30} {x+w+16},{y+70} C{x+w*.95},{y+100} {x+w*.86},{y+50} {x+w*.74},{y+66} C{x+w*.6},{y+92} {x+w*.5},{y+48} {x+w*.36},{y+70} C{x+w*.22},{y+96} {x+w*.1},{y+60} {x-18},{y+62}Z','url(#snow)','#6d8fc4',4)
    return f'<g transform="translate({2048 if side>0 else 0},0) scale({-1 if side>0 else 1},1)">{o}</g>'
def minipine(x,b,s):
    o=f'<g transform="translate({x:.0f},{b:.0f}) scale({s:.2f})"><rect x="-5" y="-14" width="10" height="16" fill="#6b4a3c"/>'
    for y,w in((-8,38),(-36,31),(-62,23)):
        o+=path(f'M{-w},{y} Q0,{y+14} {w},{y} L0,{y-50}Z','#2f7f6d','#1e5560',3)+path(f'M{-w*.6},{y-14} Q{-w*.2},{y-4} 0,{y-13} Q{w*.3},{y-3} {w*.55},{y-16} L0,{y-50}Z','#f4faff')
    return o+'</g>'
r=random.Random(4)
defs=lg('sky',[(0,'#1d6fdc'),(.35,'#3f9bef'),(.7,'#93d3f7'),(1,'#e4f7fc')])+'<filter id="soft" x="-20%" y="-30%" width="140%" height="160%"><feGaussianBlur stdDeviation="5"/></filter><filter id="b30" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="26"/></filter>'+'<linearGradient id="mist" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#dff3ff" stop-opacity="0"/><stop offset="1" stop-color="#dff3ff" stop-opacity=".6"/></linearGradient>'+lg('hill',[(0,'#ffffff'),(1,'#e8f0fe')])
# Three layers that slide at different speeds. Each repeats sideways, so nothing may touch the left or right end
# unless it continues on the other side. The sky colour is drawn by the game.
b=cloud(560,190,.95,1)+cloud(1500,330,1.0,2,-1)+cloud(760,430,.42,5)+cloud(1480,560,.5,7,-1)
render('env/bg_clouds',2048,700,b,defs)
b=''
for x,w,h in((420,420,230),(760,360,180),(1200,460,250),(2900,460,260),(3250,380,190),(3600,420,230)): b+=peak(x,690,w,h,'#b9d8f3','#95bde6','#f5fbff',r)
for x,w,h in((2118,300,185),(1978,260,215),(2048,260,130)): b+=peak(x,690,w,h,'#a8cdf0','#82afe0','#f8fcff',r)
b+=f'<g transform="translate(1024,-320)">{arch()}</g>'
b+=f'<g transform="translate(0,-320)">{rockwall(-1)}</g><g transform="translate(2048,-320)">{rockwall(1)}</g>'
b+='<rect y="240" width="4096" height="460" fill="url(#mist)"/>'
render('env/bg_far',4096,700,b,defs)
b=''
for i in range(70):
    s=r.uniform(.6,1.25); b+=minipine(r.uniform(80,1968),196+r.uniform(-8,6),s)
render('env/bg_mid',2048,200,b,defs)

# ---------- landmarks of the coast and the ice field
render('env/lighthouse',260,760,lighthouse(130,735,3.4)+path('M6,756 C20,700 90,724 130,716 C180,706 240,712 254,756Z','url(#snow)','#8fb0de',5))
g=path('M20,330 C20,130 150,30 300,30 C450,30 580,130 580,330Z','#e6f3ff',NAVY,9)+path('M440,70 C530,120 580,210 580,330 L470,330 C480,220 470,130 440,70Z','#b9d6f2')
for y,x0,x1 in((110,130,470),(190,62,538),(265,30,570)): g+=path(f'M{x0},{y} Q300,{y-26} {x1},{y}','none','#8fb3dc',6)
for x,y0,y1 in((240,36,100),(370,38,102),(160,100,180),(450,100,180),(90,186,258),(520,186,258)): g+=path(f'M{x},{y0} L{x-4},{y1}','none','#8fb3dc',6)
g+=path('M190,334 L190,250 C190,150 410,150 410,250 L410,334Z','#f7fbff',NAVY,9)+path('M228,334 L228,262 C228,190 372,190 372,262 L372,334Z','#2d4672',NAVY,7)+path('M2,346 C40,306 120,334 180,324 L420,324 C480,334 560,306 598,346Z','url(#snow)','#8fb0de',5)
render('env/igloo',600,350,g)
g=''
for x,w,h,t in((120,90,300,-30),(400,100,340,40),(190,110,440,-14),(320,120,520,16),(250,90,250,0)):
    g+=poly([(x-w/2,560),(x-w*.4+t,560-h*.75),(x+t,560-h),(x+w*.4+t,560-h*.7),(x+w/2,560)],'#8fd8f6',NAVY,8)+poly([(x-w/2+6,560),(x-w*.4+t+4,560-h*.75),(x+t,560-h+8),(x-w*.05,560)],'#dff7ff')+poly([(x+w*.16,560),(x+t,560-h+10),(x+w*.4+t-4,560-h*.7),(x+w/2-5,560)],'#5aa9dd')
render('env/ice_spikes',520,580,g+path('M6,578 C40,530 130,560 250,548 C380,536 470,540 514,578Z','url(#snow)','#8fb0de',5))

# ---------- cliff
def snowcap(d): return path(d,'url(#snow)','#6d8fc4',6)
c=''
for p,col in(([(60,600),(90,330),(180,250),(330,262),(330,600)],'#c29b79'),([(330,600),(318,256),(440,270),(500,600)],'#a17b60'),([(440,268),(560,330),(590,600),(490,600)],'#7e5d4f'),
 ([(230,600),(260,420),(400,390),(420,600)],'#cda684'),([(400,390),(540,400),(700,460),(720,600),(415,600)],'#95705a'),([(600,425),(700,460),(720,600),(610,600)],'#745447')): c+=poly(p,col,'#4d3850',6)
c+=path('M95,420 L180,440 L250,425 M120,520 L210,510 M470,470 L560,490 L600,480 M450,545 L520,530 M330,470 l-20,60 l14,60','none','#5d4248',5)
c+=snowcap('M66,350 C60,250 150,170 270,172 C420,170 560,230 585,345 C560,390 530,330 490,342 C450,360 440,310 390,322 C340,340 330,380 280,352 C240,330 220,372 180,356 C140,338 110,400 66,350Z')
c+=snowcap('M240,440 C250,370 380,340 480,352 C600,360 700,410 722,480 C690,520 660,460 620,474 C580,490 560,440 510,446 C450,456 440,490 390,462 C340,440 290,490 240,440Z')
c+=snowcap('M20,616 C40,560 110,590 170,572 C260,560 320,600 400,576 C500,560 560,590 640,570 C720,566 750,590 760,616 Z')
render('env/cliff',768,620,c)

# ---------- gifts
def gift(n,box,dark,lid,rib,ribd):
    g=poly([(60,220),(300,220),(300,440),(60,440)],box,NAVY,9)+poly([(300,220),(372,196),(372,410),(300,440)],dark,NAVY,9)
    g+=poly([(155,220),(210,220),(210,440),(155,440)],rib,NAVY,6)+poly([(328,210),(348,204),(348,418),(328,428)],ribd,NAVY,5)
    g+=poly([(40,165),(316,165),(316,235),(40,235)],lid,NAVY,9)+poly([(316,165),(392,140),(392,206),(316,235)],dark,NAVY,9)+poly([(40,165),(130,138),(392,138),(316,165)],lid,NAVY,9)
    g+=poly([(155,165),(210,165),(210,235),(155,235)],rib,NAVY,6)
    g+=path('M205,150 C120,150 60,100 92,56 C130,16 200,80 210,145Z',rib,NAVY,9)+path('M215,150 C300,150 360,92 326,50 C290,16 222,80 210,145Z',rib,NAVY,9)
    g+=path('M185,130 C140,120 112,96 120,80 C140,70 176,100 190,130Z',ribd)+path('M238,130 C284,116 308,88 298,74 C278,66 246,98 232,130Z',ribd)+f'<ellipse cx="210" cy="146" rx="30" ry="22" fill="{rib}" stroke="{NAVY}" stroke-width="8"/>'
    g+='<rect x="76" y="250" width="16" height="130" rx="8" fill="#fff" opacity=".3"/>'
    g+=path('M8,462 C20,416 80,440 130,424 C200,410 250,440 310,420 C370,404 420,420 432,462Z','url(#snow)','#8fb0de',5)
    render('env/'+n,440,466,g)
gift('gift_red','#df3b3b','#a92535','#ee4f48','#ffc93f','#dd8f22'); gift('gift_green','#2f9e58','#1f7348','#3cb568','#f04a4a','#b82b3a')

# ---------- tower
t=''
W,WD,WL='#9a6642','#6f4632','#b98355'
def beam(x1,y1,x2,y2,w,c=W): return path(f'M{x1},{y1} L{x2},{y2}','none',NAVY,w+10)+path(f'M{x1},{y1} L{x2},{y2}','none',c,w)
t+=beam(150,320,120,735,20,WD)+beam(350,320,380,735,20,WD)
for y1,y2 in((340,520),(540,720)): t+=beam(112,y2,388,y1,16,WD)+beam(112,y1,388,y2,16,W)
t+=beam(90,320,70,740,30,WL)+beam(410,320,430,740,30,W)+beam(72,530,428,530,22,WL)
t+=poly([(120,130),(380,130),(380,220),(120,220)],'#4a3040',NAVY,8)+beam(120,120,120,230,18,WL)+beam(380,120,380,230,18,W)+beam(250,120,250,230,12,WD)
t+=poly([(44,215),(456,215),(440,330),(60,330)],W,NAVY,10)
for i in range(1,8): t+=path(f'M{44+i*51.5},{218} L{60+i*47.5},{328}','none',WD,5)
t+=beam(34,214,466,214,22,WL)
t+=poly([(40,130),(130,56),(370,56),(460,130)],WD,NAVY,9)
t+=snowcap('M22,132 C40,90 100,28 180,26 C260,8 330,20 378,40 C430,64 470,104 478,132 C450,158 430,124 400,134 C370,150 350,120 300,132 C250,148 230,122 190,134 C150,150 120,124 90,136 C60,150 40,150 22,132Z')
t+=f'<circle cx="250" cy="432" r="56" fill="none" stroke="{NAVY}" stroke-width="44"/><circle cx="250" cy="432" r="56" fill="none" stroke="#2f8a55" stroke-width="32"/><circle cx="250" cy="432" r="58" fill="none" stroke="#57b673" stroke-width="10" stroke-dasharray="12 10"/>'
for i in range(7):
    a=i*2*math.pi/7; t+=f'<circle cx="{250+56*math.cos(a):.0f}" cy="{432+56*math.sin(a):.0f}" r="8" fill="#ff5a52"/>'
t+=path('M250,492 l-34,-14 v34Z M250,492 l34,-14 v34Z','#e8413f',NAVY,5)
for x in(140,205,320): t+=path(f'M{x},548 h32 v44 q0,10 10,12 l16,4 q8,18 -10,22 l-36,-4 q-14,-4 -12,-20Z','#e0403f',NAVY,6)+f'<rect x="{x-5}" y="540" width="42" height="18" rx="8" fill="#fff" stroke="{NAVY}" stroke-width="5"/>'
t+=snowcap('M10,764 C20,710 90,730 140,722 C220,706 280,736 350,720 C420,706 480,724 492,764Z')
render('env/tower',500,768,t)

# ---------- windmill
m=lg('mast',[(0,'#ffffff'),(.55,'#eef2fb'),(1,'#a9b9da')],0,0,1,0)
t=poly([(34,20),(62,20),(76,720),(20,720)],'url(#mast)',NAVY,7)
t+=poly([(24,560),(72,560),(74,640),(22,640)],'#e04b4b',NAVY,5)+poly([(29,400),(67,400),(69,480),(27,480)],'#e04b4b',NAVY,5)
t+=path('M0,738 C6,704 30,712 48,708 C70,704 92,712 96,738Z','url(#snow)','#8fb0de',5)
render('env/windmill_mast',96,740,t,m)
t=''
for i in range(3):
    t+=f'<g transform="rotate({i*120} 256 256)">'+path('M248,250 C226,200 236,110 252,10 C262,10 268,60 268,250Z','#fbfdff',NAVY,6)
    t+=path('M240,96 L264,96 C265,120 266,140 267,156 L233,156 C234,136 237,116 240,96Z','#e04b4b')+path('M250,30 C253,14 260,14 262,40 L263,58 L245,58Z','#e04b4b')+'</g>'
t+=f'<circle cx="256" cy="256" r="24" fill="#f6f8ff" stroke="{NAVY}" stroke-width="7"/><circle cx="256" cy="256" r="9" fill="#e04b4b"/>'
render('env/windmill_blades',512,512,t)

# ---------- rock obstacle
def rock(n,h):
    k=h/400; q=lambda p:[(x,y*k) for x,y in p]
    g=poly(q([(40,380),(70,190),(170,90),(300,70),(420,160),(470,380)]),'#a17b60',NAVY,10)
    g+=poly(q([(40,380),(70,190),(170,90),(210,220),(170,380)]),'#c9a27f')+poly(q([(300,70),(420,160),(470,380),(360,380),(330,220)]),'#795849')+poly(q([(210,220),(330,220),(360,380),(170,380)]),'#8f6b54')
    g+=path(f'M170,{90*k} L210,{220*k} L170,{380*k} M210,{220*k} L330,{220*k} L360,{380*k} M330,{220*k} L300,{70*k}','none','#5d4248',5)+poly(q([(40,380),(70,190),(170,90),(300,70),(420,160),(470,380)]),'none',NAVY,10)
    g+=snowcap(f'M92,{176*k} C96,{130*k} 130,{78*k} 176,{70*k} C210,{40*k} 290,{40*k} 318,{58*k} C370,{72*k} 420,{116*k} 438,{166*k} C424,{196*k} 400,{168*k} 378,{158*k} C352,{150*k} 336,{112*k} 300,{112*k} C266,{112*k} 258,{150*k} 224,{146*k} C196,{140*k} 186,{124*k} 160,{144*k} C136,{166*k} 116,{206*k} 92,{176*k}Z')
    g+=snowcap(f'M10,{h-6} C30,{h-54} 100,{h-30} 160,{h-44} C240,{h-58} 300,{h-30} 370,{h-44} C440,{h-56} 490,{h-40} 502,{h-6}Z')
    render(n,512,h,g)
rock('obstacles/rock',400); rock('env/rock_snowy',470)

# ---------- gem
g=lg('gl',[(0,'#eafcff'),(1,'#6fd4ff')])
P=[(40,130),(130,30),(382,30),(472,130),(256,400)]
t=poly(P,'#2f9bf0',NAVY,16)
for p,c in(([(40,130),(130,30),(170,130)],'#8fe0ff'),([(130,30),(256,30),(170,130)],'#d8f8ff'),([(256,30),(342,130),(170,130)],'#7fd6ff'),([(256,30),(382,30),(342,130)],'#bdeeff'),([(382,30),(472,130),(342,130)],'#4db4f7'),
 ([(40,130),(170,130),(256,400)],'#4fb9fb'),([(170,130),(342,130),(256,400)],'#8bdcff'),([(342,130),(472,130),(256,400)],'#1f7fdd')): t+=poly(p,c,'#e9fbff',3)
t+=poly(P,'none',NAVY,14)+star(150,90,34,'#ffffff')
render('pickups/crystal',512,420,t,g)

# ---------- sleds
def sled(n,a,b_,rim,rimd,run,rund,tier):
    d=lg('deck',[(0,a),(1,b_)],0,0,1,1)+lg('rim',[(0,rim),(1,rimd)],0,0,1,0)
    t=''
    for s in(-1,1):
        X=lambda v:384+s*v
        t+=path(f'M{X(196)},250 L{X(236)},372','none',NAVY,48)+path(f'M{X(196)},250 L{X(236)},372','none',rund,34)
        t+=path(f'M{X(210)},330 L{X(252)},430','none',NAVY,62)+path(f'M{X(210)},330 L{X(252)},430','none',run,44)+path(f'M{X(206)},336 L{X(244)},424','none','#ffffff',8,'opacity=".55"')
        t+=path(f'M{X(176)},120 C{X(246)},20 {X(300)},90 {X(290)},230','none',NAVY,32)+path(f'M{X(176)},120 C{X(246)},20 {X(300)},90 {X(290)},230','none',run,18)
    t+=path('M214,70 Q220,44 250,44 L518,44 Q548,44 554,70 L652,236 Q672,300 620,322 Q384,352 148,322 Q96,300 116,236Z',rimd,NAVY,12)
    t+=path('M214,66 Q220,44 250,44 L518,44 Q548,44 554,66 L650,226 Q668,276 618,290 Q384,316 150,290 Q100,276 118,226Z','url(#rim)',NAVY,7)
    t+=path('M246,76 L522,76 L606,224 Q612,254 580,258 Q384,278 188,258 Q156,254 162,224Z','url(#deck)',NAVY,5)
    if tier==1:
        for x1,x2 in((300,268),(356,346),(412,422),(468,500)): t+=path(f'M{x1},78 L{x2},264','none','#6f4632',6)
    else:
        t+=path('M290,84 L350,84 L300,262 L214,256Z','#ffffff','none',0,'opacity=".25"')+path('M372,84 L392,84 L366,266 L336,266Z','#ffffff','none',0,'opacity=".2"')
    t+=path('M160,300 Q384,326 608,300','none','#ffffff',9,'opacity=".6"')
    if tier>=4: t+=star(560,120,24,'#fff')+star(220,220,20,'#fff')+star(470,220,14,'#fff')
    if tier==5: t+=f'<circle cx="384" cy="306" r="26" fill="#fff3b0" stroke="{NAVY}" stroke-width="7"/><circle cx="384" cy="306" r="12" fill="#ff9c2f"/>'
    render('sleds/'+n,768,470,t,d)
sled('sled_1','#c98f58','#a56c40','#dba76c','#8a5636','#c98f58','#8a5636',1)
sled('sled_2','#7be3a5','#2fa36b','#a9f2c5','#2a8f60','#8deab2','#23785a',2)
sled('sled_3','#7cc4ff','#2f78e0','#b5e8ff','#2c62c9','#9adcff','#2a59b5',3)
sled('sled_4','#8f7bff','#b45cf0','#6ff0ff','#7a4be0','#84ecff','#7340cf',4)
sled('sled_5','#ffd84f','#f29a22','#fff0a0','#d97f1c','#ffe373','#c56f1b',5)
sled('sled_rival','#5a3a6b','#2f1f42','#ff6a5c','#a01f3b','#ff5a52','#7c1f3c',3)

# ---------- user's pictures
N=G+'needs/'
def fit(im,w):
    im=im.crop(im.getchannel('A').point(lambda v:255 if v>24 else 0).getbbox()); return im.resize((w,round(im.height*w/im.width)),Image.LANCZOS)
pine=fit(Image.open(N+'pine_tree.png').convert('RGBA'),440); hp=pine.height
base=lambda w,h,m: path(f'M{m},{h-4} C{m+w*.06},{h-58} {w*.28},{h-34} {w*.42},{h-46} C{w*.58},{h-62} {w*.72},{h-36} {w*.86},{h-44} C{w*.95},{h-48} {w-m-6},{h-28} {w-m},{h-4}Z','url(#snow)')
render('env/pine',440,hp+14,f'<image href="{b64(pine)}" width="440" height="{hp}"/><ellipse cx="220" cy="{hp}" rx="92" ry="17" fill="#eef5ff"/>')
L=''
for i,(x,y) in enumerate([(150,208),(200,232),(252,226),(296,200),(110,350),(168,384),(228,392),(290,376),(344,346),(56,520),(112,556),(176,582),(248,588),(318,566),(386,524)]):
    y=y*hp/690; c=['#ff5b5b','#ffd447','#57c8ff','#ff8ad8'][i%4]; L+=f'<circle cx="{x}" cy="{y+40:.0f}" r="20" fill="{c}" opacity=".3"/><circle cx="{x}" cy="{y+40:.0f}" r="11" fill="{c}" stroke="{NAVY}" stroke-width="3"/>'
sp=[]
for i in range(10):
    a=i*math.pi/5; q=44 if i%2==0 else 20; sp.append((220+q*math.sin(a),50-q*math.cos(a)))
render('env/pine_lights',440,hp+54,f'<image href="{b64(pine)}" y="40" width="440" height="{hp}"/><ellipse cx="220" cy="{hp+40}" rx="92" ry="17" fill="#eef5ff"/>'+L+poly(sp,'#ffd23f','#a8651c',6))
house=fit(Image.open(N+'house.png').convert('RGBA'),600); hh=house.height
mound=path(f'M0,{hh+26} C10,{hh-90} 70,{hh-118} 130,{hh-92} C190,{hh-70} 240,{hh-44} 330,{hh-34} C420,{hh-42} 480,{hh-74} 540,{hh-92} C610,{hh-112} 660,{hh-80} 680,{hh+26}Z','url(#snow)','#a9c4ea',4)
render('env/house',680,hh+28,f'<image href="{b64(house)}" x="40" width="600" height="{hh}"/>'+mound)
hyd=fit(Image.open(N+'hydrant.png').convert('RGBA'),300); h2=hyd.height
render('obstacles/hydrant',340,h2+16,f'<image href="{b64(hyd)}" x="20" width="300" height="{h2}"/>'+path(f'M0,{h2+14} C10,{h2-34} 60,{h2-12} 110,{h2-22} C170,{h2-34} 220,{h2-8} 270,{h2-22} C310,{h2-32} 336,{h2-16} 340,{h2+14}Z','url(#snow)','#8fb0de',4))
# ramp: turn the deck to face the player
import numpy as np
if not only or 'ramp' in only:
    k=1024/800
    src=[(95*k,537*k),(500*k,655*k),(728*k,262*k),(305*k,138*k)]
    dst=[(60,400),(708,400),(600,90),(168,90)]
    A=[];B=[]
    for (X,Y),(x,y) in zip(dst,src):
        A+= [[X,Y,1,0,0,0,-x*X,-x*Y],[0,0,0,X,Y,1,-y*X,-y*Y]]; B+=[x,y]
    co=np.linalg.solve(np.array(A,float),np.array(B,float))
    im=Image.open(N+'ramp.png').convert('RGBA').transform((768,480),Image.PERSPECTIVE,tuple(co),Image.BICUBIC)
    im.save(OUT+'ramp_raw.png')
    render('obstacles/ramp',768,480,poly([(600,92),(640,150),(716,440),(690,440)],'#6f4632',NAVY,6)+f'<clipPath id="k"><polygon points="20,60 606,60 640,178 700,410 740,480 0,480 0,330"/></clipPath><image clip-path="url(#k)" href="{b64(im)}" width="768" height="480"/>'+path('M10,474 C24,430 90,424 150,432 C230,446 300,438 380,442 C470,448 540,438 600,430 C670,418 744,430 758,474Z','url(#snow)'))
