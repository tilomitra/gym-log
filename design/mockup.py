from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics as fm
from reportlab.pdfbase.ttfonts import TTFont
from fonts import sources, fontfile
from math import pi,cos,sin
from pathlib import Path
import fitz
for font in sources:fm.registerFont(TTFont(font,fontfile(font)))
W,H=393,852
ink='#FAFAFA'
accent='#FF4249'
muted='#ABAEB4'
panel='#1C1D20'
line='#313236'
bg='#0D0E10'
green='#91EAC1'
pale='#1B372C'
def col(c):return HexColor(c)
def rect(x,y,w,h,r=0,c=ink,stroke=None,lw=1):
    C.setFillColor(col(c));C.setLineWidth(lw)
    if stroke:C.setStrokeColor(col(stroke))
    C.roundRect(x,H-y-h,w,h,r,stroke=int(bool(stroke)),fill=1)
def circ(x,y,r,c=ink):
    C.setFillColor(col(c));C.circle(x,H-y,r,stroke=0,fill=1)
def txt(x,y,t,size,font='medium',c=ink,a='l',track=0):
    t=str(t)
    width=fm.stringWidth(t,font,size)+track*(len(t)-1)
    if a=='c':x-=width/2
    if a=='r':x-=width
    C.setFillColor(col(c));tt=C.beginText(x,H-y);tt.setFont(font,size)
    tt.setCharSpace(track);tt.textOut(t);tt.setCharSpace(0);C.drawText(tt)
def path(pts,c=ink,lw=1.75,fill=False):
    p=C.beginPath();p.moveTo(pts[0][0],H-pts[0][1])
    for x,y in pts[1:]:p.lineTo(x,H-y)
    C.setLineCap(1);C.setLineJoin(1);C.setLineWidth(lw)
    if fill:p.close();C.setFillColor(col(c))
    else:C.setStrokeColor(col(c))
    C.drawPath(p,stroke=int(not fill),fill=int(fill))
def ln(x,y,X,z,c=line,lw=.85):path([(x,y),(X,z)],c,lw)
def ring(x,y,r,c=ink,w=1.8):
    C.setStrokeColor(col(c));C.setLineWidth(w);C.circle(x,H-y,r,stroke=1,fill=0)
def link(x,y,w,h,page):
    if not board and page:C.linkRect('',page,(x,H-y-h,x+w,H-y),relative=1,thickness=0)
def clip(x,y,w,h,r):
    C.saveState();p=C.beginPath();p.roundRect(x,H-y-h,w,h,r);C.clipPath(p,stroke=0)
def icon(name,x,y,s=22,c=ink):
    C.saveState();C.translate(x,H-y);C.scale(s/24,s/24);C.translate(0,-H)
    def p(*xy,w=2):path(list(zip(xy[::2],xy[1::2])),c,w)
    if name=='check':p(-6,0,-2,4,6,-4,w=2.55)
    if name=='down':p(-5,-2,0,3,5,-2)
    if name=='right':p(-2,-5,3,0,-2,5)
    if name=='back':p(2,-5,-3,0,2,5)
    if name=='arrow':p(-8,0,8,0);p(2,-6,8,0,2,6)
    if name in ('plus','minus'):p(-6,0,6,0)
    if name=='plus':p(0,-6,0,6)
    if name=='clock':ring(0,0,9,c,2);p(0,-5,0,0,3,2)
    if name=='timer':ring(0,1.5,8,c,2);p(0,1.5,3,-2);p(-2,-10,2,-10);p(6,-5,8,-7)
    if name=='play':path([(-5,-7),(7,0),(-5,7)],c,fill=True)
    if name=='sliders':
        for i,z in [(-4,3),(4,-3)]:p(-9,i,z-2.5,i);p(z+2.5,i,9,i);ring(z,i,2.5,c)
    if name=='history':
        C.setLineWidth(2);C.setStrokeColor(col(c));C.arc(-9,H-9,9,H+9,155,-302);p(-9,-8,-9,-3,-4,-3);p(0,-4,0,0,3,2)
    if name=='chart':
        for i,h in enumerate([4,10,7,16]):rect(-10+i*5.8,8-h,3.2,h,1.4,c)
    if name=='trend':p(-9,6,-2,-1,2,3,10,-6);p(4,-6,10,-6,10,0)
    if name=='db':
        C.translate(0,H);C.rotate(42);C.translate(0,-H)
        p(-5,0,5,0,w=2.6)
        for j in [-1,1]:
            p(j*6,-6,j*6,6,w=3.4);p(j*10,-3.4,j*10,3.4,w=2.3)
    if name=='stack':
        for i in range(3):rect(-8,-6+i*5,16,4,1.2,c);circ(0,-4+i*5,.85,bg)
        p(-4,-9,-4,-6);p(4,-9,4,-6)
    if name=='plate':
        for r in [9,5.8,1.6]:ring(0,0,r,c,1.7)
    if name=='trophy':
        p(-6,-8,6,-8,6,-2,5,1,3,3,0,4,-3,3,-5,1,-6,-2,-6,-8)
        for j in [-1,1]:p(6*j,-6,10*j,-6,10*j,-4,9*j,-1,6*j,0)
        p(0,4,0,9);p(-5,9,5,9)
    if name=='calendar':
        rect(-9,-7,18,16,3,bg,c,1.9);p(-5,-10,-5,-5);p(5,-10,5,-5);p(-9,-2,9,-2)
        for i in [-4,0,4]:circ(i,3,1.1,c)
    if name=='more':
        for i in [-6,0,6]:circ(i,0,1.5,c)
    C.restoreState()
def logo(x,y,s=1):
    for i in range(3):
        u=x+i*8*s;path([(u,y+9*s),(u+7*s,y-9*s),(u+13*s,y-9*s),(u+6*s,y+9*s)],accent,fill=True)
def top():
    rect(0,0,W,H,0,bg)
    txt(50,32,'9:41',15,'bold',ink,'c',-.35)
    rect(141,11,111,30,15,'#000000')
    for i in range(4):rect(286+i*4.5,32-(4+i*2.3),3.3,4+i*2.3,1)
    for i in (4.6,8.1):
        C.setLineCap(1);C.setStrokeColor(col(ink));C.setLineWidth(2.25);C.arc(316-i,H-32-i,316+i,H-32+i,46,88)
    circ(316,31,1.55);rect(332,22,22,10,3,bg,'#929294',.9);rect(334,24,18,6,1.7);rect(355,25,1.5,4,.7,'#929294')
def homebar():rect(133,838,127,5,2.5,ink)
def nav(sel):
    rect(0,765,W,87,0,bg);ln(0,765,W,765)
    for i,(name,ic,pg) in enumerate([('Train','db','home'),('Progress','chart','progress'),('History','history','history')]):
        x=67+i*129.5;c=ink if sel==i else '#A1A2A8'
        if sel==i:rect(x-20,765,40,3,1.5,accent)
        icon(ic,x,789.5,25,accent if sel==i else c);txt(x,820,name,11.5,'bold' if sel==i else 'medium',c,'c',-.2);link(x-54,766,108,64,pg)
    homebar()
def action(y,label,pg,clr=ink,ic='arrow',x=20,w=353):
    rect(x,y,w,57,28.5,clr);color=bg if clr==ink else ink
    txt(x+w/2-10,y+35,label,17,'bold',color,'c',-.45)
    icon(ic,x+w/2+fm.stringWidth(label,'bold',17)/2+9,y+29,22,color);link(x,y,w,57,pg)
def sub(x,y,t,co=muted):txt(x,y,t.upper(),11,'bold',co,'l',.95)
def title(t):txt(20,99,t.upper(),44,'title',ink,'l',-.8)
def block(label,y):txt(20,y,label,21,'bold',ink,'l',-.8)
def settings():circ(352,82,21,panel);icon('sliders',352,82,23)
a=['Chest press','Leg press','Seated row','Leg curl','Shoulder press','Dumbbell curl','Ab crunch']
b=['Leg press','Lat pulldown','Incline chest press','Hip thrust','Triceps dip','Dumbbell reverse fly','Calf raise']
def row(t,y,target=None,number=False):
    typ='Dumbbell' if 'Dumbbell' in t else 'Machine'
    ic='db' if typ=='Dumbbell' else ('plate' if t in ['Leg press','Hip thrust'] else 'stack')
    rect(20,y+9,46,46,10,panel);icon(ic,43,y+32,25)
    txt(79,y+27,t,16,'bold',ink,'l',-.4);txt(79,y+47,typ+'   ·   3 × 8–12',13,'medium',muted,'l',-.15)
    icon('right',358,y+32,21,'#96969B');link(20,y,353,64,target)
def train(n=0):
    top();logo(20,82,1.06);txt(57,93,'GYM LOG',34,'black',ink,'l',-.45);settings()
    ln(20,163,373,163)
    for i,t in enumerate(['Full Body A','Full Body B','Open']):
        x=24+i*115
        if i==n:rect(x,161,115,3,1.5,accent)
        txt(x+57.5,145,t,15,'bold',ink if n==i else muted,'c',-.28);link(x,119,115,47,['home','B','open'][i])
    rect(20,182,353,201,16,'#000000')
    clip(20,182,353,201,16)
    C.drawImage('cover.png',20,H-366,353,201)
    C.setBlendMode('Multiply')
    C.linearGradient(20,0,373,0,[col('#222222'),col('#363636'),col('#FFFFFF')],[0,.41,.77])
    C.restoreState()
    rect(39,201,3,13,1,accent)
    sub(49,212,['Strength','Strength','Freestyle'][n],ink)
    txt(37,266,['FULL BODY A','FULL BODY B','OPEN GYM'][n],49,'title',ink,'l',-1)
    if n<2:
        icon('db',47,292,19);txt(62,297,'7 exercises',13.5,'semibold',ink,'l',-.25)
        icon('clock',166,292,16);txt(179,297,'45 min',13.5,'semibold',ink,'l',-.25)
    else:txt(40,297,'Pick your own exercises',14,'medium')
    action(311,['Start workout','Start workout','Choose exercises'][n],['set1','leg','choose'][n],x=36,w=321)
    block('This week',422);txt(373,422,'2 of 3 workouts',14,'semibold',muted,'r',-.22)
    for i,t in enumerate(['Mon','Tue','Wed','Thu','Fri','Sat','Sun']):
        x=42+i*51.5
        circ(x,459,18,ink if i in [0,2] else (bg if i==4 else panel))
        if i in [0,2]:icon('check',x,459,22,bg)
        elif i==4:ring(x,459,17.5,accent,1.75);circ(x,459,4,accent)
        txt(x,497,t,12,'bold' if i==4 else 'medium',ink if i==4 else muted,'c')
    block(['In this workout','In this workout','Recent exercises'][n],548)
    txt(371,547,'See all',14,'semibold',muted,'r');link(284,515,90,43,['allA','allB','choose'][n])
    for i,t in enumerate((b if n==1 else a)[:3]):
        row(t,564+i*65,'guide' if t=='Chest press' else ('leg' if t=='Leg press' else 'allA' if n==0 else 'allB'))
        if i<2:ln(79,628+i*65,372,628+i*65)
    nav(0)
def routine(n):
    top();circ(41,82,21,panel);icon('back',41,82,22);link(15,60,55,50,['home','B','open'][n])
    txt(196,89,['Full Body A','Full Body B','Exercises'][n],20,'bold',ink,'c',-.6)
    sub(20,143,'7 exercises   /   21 sets' if n<2 else 'Machines & dumbbells')
    for i,t in enumerate(b if n==1 else a):
        row(t,159+i*72,'guide' if t=='Chest press' else 'leg' if t=='Leg press' else None)
        if i!=6:ln(79,226+i*72,373,226+i*72)
    action(684,'Start workout' if n<2 else 'Start with chest press','leg' if n==1 else 'set1');nav(0)
def figure(x,y,w,r=18):
    clip(x,y,w,w,r);C.drawImage(still,x,H-y-w,w,w);C.restoreState()
def active(n=3,leg=False,delta=0,rep=0):
    top();circ(41,81,21,panel);icon('down',41,81,22);link(17,53,50,54,'B' if leg==True else 'home')
    txt(76,79,'Full Body B' if leg==True else 'Full Body A',17,'bold',ink,'l',-.5)
    txt(75,98,'06:50' if leg=='next' else ['00:14','02:32','04:45','05:20'][n-1],13,'medium',muted)
    rect(291,62,82,39,19.5,panel);txt(332,87,'Finish',14,'bold',ink,'c');link(291,58,82,46,'history')
    for i in range(7):rect(20+i*51,119,47,5,2.5,accent if i==0 or (i==1 and leg=='next') else line)
    sub(21,162,'Exercise 2 of 7' if leg=='next' else 'Exercise 1 of 7')
    txt(18,208,'LEG PRESS' if leg else 'CHEST PRESS',43,'title',ink,'l',-.8)
    txt(21,235,'Machine   ·   '+('Legs' if leg else 'Chest'),14,'medium',muted)
    icon('trophy',31,268,19);txt(48,273,'Best  '+('200' if leg else str(95+delta) if n==4 else '90')+' lb',14,'semibold')
    if not leg:
        figure(236,145,137)
        rect(252,242,105,31,15.5,bg);icon('play',273,257,15,ink);txt(286,262,'How to',13,'semibold',ink);link(224,139,154,150,'guide'+str(n))
    else:
        rect(239,145,134,137,18,panel);icon('plate',306,214,67)
    for x,label in zip([49,148,257,340],['SET','LAST TIME','TODAY','']):
        txt(x,323,label,11,'bold',muted,'c',.85)
    for i in range(3):
        y=357+50*i;done=i<n-1;now=i==n-1;previous=[90,90,90][i] if not leg else 200
        weight=previous+(5 if i==2 and not leg else 0)+(delta if now or i==2 else 0)
        reps=[10,10,8][i]+(rep if now or i==2 else 0)
        if now:rect(20,y-23,353,46,10,'#341D21');rect(20,y-12,3,24,1.5,accent)
        if done and i<2 and i<n-2:ln(28,y+24,365,y+24)
        txt(49,y+6,i+1,16,'bold',ink if done or now else muted,'c')
        txt(148,y+5,f'{previous} lb × {[10,10,8][i]}',14,'medium',muted,'c',-.23)
        txt(257,y+6,f'{weight} lb × {reps}' if done or now else '—',15,'bold',ink if done or now else muted,'c',-.25)
        if done:circ(341,y,11,ink);icon('check',341,y,18,bg)
        elif now:ring(341,y,9.5,accent,1.7);circ(341,y,4,accent)
        else:ring(341,y,9.5,'#55565A',1.6)
    if n<=3:
        for i,(x,t,v) in enumerate([(20,'Weight (lb)',(200 if leg else 95 if n==3 else 90)+delta),(202,'Reps',(8 if n==3 else 10)+rep)]):
            rect(x,501,171,116,14,panel)
            txt(x+85.5,530,t,14,'semibold',muted,'c',-.3)
            txt(x+85.5,589,v,41 if v<100 else 34,'bold',ink,'c',-1.7)
            for j in [-1,1]:
                X=x+85.5+58*j;circ(X,574,21,'#353639');icon('minus' if j<0 else 'plus',X,574,25)
                if n==3 and not leg:
                    d=delta+(j*5 if not i else 0);r=rep+(j if i else 0)
                    if abs(d)<=5 and abs(r)<=1:link(X-22,551,44,46,('set3' if (d,r)==(0,0) else f'edit{d}_{r}'))
        action(635,'Log set '+str(n),'home' if leg=='next' else 'B' if leg else 'set'+str(n+1) if n<3 else ('rest' if not delta and not rep else f'rest{delta}_{rep}'),ink,'check')
        icon('timer',37,724,21,muted);txt(56,729,'Auto rest',14,'semibold',muted)
        txt(365,729,'1:30',15,'bold',ink,'r')
        ln(20,753,373,753)
        sub(21,794,'Up next');txt(98,795,'Seated row' if leg=='next' else 'Lat pulldown' if leg else 'Leg press',16,'bold',ink,'l',-.45);icon('right',356,789,21,muted)
    else:
        rect(20,505,353,64,15,'#431D22');icon('trophy',50,537,25)
        txt(75,543,f'New best!  {95+delta} lb × {8+rep}' if delta>=0 else 'Chest press complete',18,'bold',ink,'l',-.5)
        txt(196,620,'Rest timer',15,'semibold',muted,'c');txt(196,696,'1:30',72,'bold',ink,'c',-3.2)
        action(724,'Next exercise','legA');txt(196,817,'View progress',15,'semibold',ink,'c');link(70,785,250,45,'progress')
    homebar()
def guide(back='set3'):
    top();circ(41,82,21,panel);icon('back',41,82);link(14,57,54,50,back)
    txt(196,89,'Chest press',19,'bold',ink,'c',-.5)
    figure(20,124,353,24)
    if still=='demo.png':
        rect(37,425,99,34,17,bg);icon('play',56,442,14,ink);txt(71,447,'Replay',14,'semibold',ink)
    else:
        rect(37,425,99,34,17,bg);rect(52,436,4,12,1,ink);rect(59,436,4,12,1,ink)
        txt(72,447,'Press' if frame<36 else 'Return',14,'semibold',ink)
    block('How to do it',518)
    for i,(t,d) in enumerate([('Set the seat','Line up the handles with mid-chest.'),('Press forward','Keep your feet flat and your back supported.'),('Return slowly','Bend your elbows until you feel a light stretch.')]):
        y=559+i*65;circ(36,y,15,panel);txt(36,y+5,i+1,14,'bold',ink,'c');txt(61,y,t,16,'bold',ink,'l',-.3);txt(61,y+22,d,13,'medium',muted,'l',-.24)
    action(750,'Back to workout' if back!='home' else 'Back to training',back);homebar()
def graph():
    rect(20,200,353,337,16,panel)
    sub(39,232,'Max weight');txt(37,294,'95',58,'bold',ink,'l',-2.7);txt(113,293,'lb',23,'semibold',muted)
    rect(248,248,104,34,17,pale);icon('trend',269,265,18,green);txt(284,270,'+20 lb',14,'bold',green)
    vals=[75,80,80,85,80,85,90,95];pts=[]
    for i,v in enumerate([100,90,80,70]):
        y=322+i*37;txt(39,y+4,v,11,'medium',muted);ln(71,y,350,y,'#37383B')
    for i,v in enumerate(vals):pts.append((76+i*38.4,433-(v-70)*3.7))
    C.saveState()
    p=C.beginPath();p.moveTo(76,H-433)
    for x,y in pts:p.lineTo(x,H-y)
    p.lineTo(pts[-1][0],H-433);p.close();C.clipPath(p,stroke=0)
    C.linearGradient(0,H-433,0,H-328,[col(panel),col('#8B2833')]);C.restoreState()
    path(pts,accent,3)
    for i,(x,y) in enumerate(pts):
        circ(x,y,5 if i!=7 else 8,accent);circ(x,y,2.4 if i!=7 else 4.8,panel if i!=7 else ink)
    for x,t in [(76,'Sep 5'),(153,'Sep 19'),(230,'Oct 3'),(306,'Oct 17')]:
        txt(x,455,t,11,'medium',muted,'c')
    for i,t in enumerate(['1M','2M','6M','1Y','All']):
        x=36+i*65
        if i==1:rect(x,476,63,41,20.5,ink)
        txt(x+31,501,t,13,'semibold',bg if i==1 else muted,'c')
def progress():
    top();title('Progress');circ(352,82,21,panel);icon('calendar',352,82,22);link(325,55,55,55,'history')
    rect(20,128,353,55,12,bg,'#393B40',1.2);icon('stack',49,155,23)
    txt(73,161,'Chest press',17,'semibold',ink,'l',-.35);icon('down',344,156,21);link(20,128,353,55,'choose')
    graph();block('Personal bests',581)
    for i,(t,v,ic,pts) in enumerate([('Chest press','95 lb','stack',[1,3,3,5,4,6,7,9]),('Leg press','200 lb','plate',[1,2,4,4,6,5,8,9]),('Dumbbell curl','25 lb','db',[1,2,1,4,4,6,6,7])]):
        y=618+i*55;rect(20,y-20,40,40,12,'#3F1D24' if i==0 else panel);icon(ic,40,y,22,accent if i==0 else ink)
        txt(72,y+5,t,15,'semibold',ink,'l',-.35);txt(371,y+5,v,16,'bold',ink,'r',-.5)
        xy=[(222+j*8,y+11-2.5*u) for j,u in enumerate(pts)]
        path(xy,accent,2.3)
        if i<2:ln(72,y+27,372,y+27)
    nav(1)
def history():
    top();title('History');circ(352,82,21,panel);icon('calendar',352,82,22)
    sub(21,151,'October')
    for i,(date,day,t,details) in enumerate([('22','Wed','Full Body B','43 min   ·   21 sets'),('20','Mon','Full Body A','46 min   ·   21 sets'),('17','Fri','Full Body B','48 min   ·   21 sets'),('15','Wed','Open','28 min   ·   12 sets'),('13','Mon','Full Body A','44 min   ·   21 sets'),('10','Fri','Full Body B','45 min   ·   21 sets')]):
        y=172+94*i;rect(20,y,353,81,18,panel)
        txt(59,y+32,day,12,'semibold',muted,'c');txt(59,y+58,date,22,'bold',ink,'c',-.6);ln(94,y+18,94,y+63,line)
        txt(114,y+36,t,17,'bold',ink,'l',-.45);txt(114,y+57,details,13,'medium',muted)
        icon('right',347,y+41,21,muted);link(20,y,353,81,{'Full Body B':'allB','Full Body A':'allA','Open':'open'}[t])
    nav(2)
still='demo.png'
board=False
C=canvas.Canvas('Gym-Log-Carbon.pdf',pagesize=(W,H),pageCompression=1)
C.setTitle('Gym Log • iPhone design mockup')
def page(tag,fn,*args):
    C.bookmarkPage(tag,fit='Fit')
    fn(*args);C.showPage()
page('home',train);page('set1',active,1);page('set2',active,2);page('set3',active,3)
page('guide',guide,'home');page('rest',active,4);page('progress',progress);page('history',history)
page('B',train,1);page('open',train,2);page('allA',routine,0);page('allB',routine,1);page('choose',routine,2);page('leg',active,1,True)
page('legA',active,1,'next')
for n in range(1,5):page('guide'+str(n),guide,'set'+str(n) if n<=3 else 'rest')
for d in [-5,0,5]:
    for r in [-1,0,1]:
        if (d,r)==(0,0):continue
        page(f'edit{d}_{r}',active,3,False,d,r);page(f'rest{d}_{r}',active,4,False,d,r)
C.save()
board=True
C=canvas.Canvas('../../scratch/overview.pdf',pagesize=(1359,964),pageCompression=1)
rect(0,-112,1359,964,0,'#E8E8E5')
for i,fn in enumerate((train,active,progress)):
    C.saveState();C.translate(48+i*435,56)
    for j,color in enumerate(['#E4E4E1','#E1E1DF','#DEDEDB','#DBDBD8','#D4D4D1','#CDCDCB','#C5C5C3','#BEBEBC']):
        u=17-j*1.5;rect(-u,-u+12,W+u*2,H+u*2,58+u,color)
    for u,color in [(8,'#6B6B69'),(7,'#A6A6A3'),(6,'#111112')]:rect(-u,-u,W+u*2,H+u*2,48+u,color)
    clip(0,0,W,H,48);fn();C.restoreState();C.restoreState()
C.showPage();C.save()
with fitz.open('../../scratch/overview.pdf') as doc:
    for scale,out in [(2,'Gym-Log-Carbon.png'),(1,'../../scratch/overview.png')]:
        doc[0].get_pixmap(matrix=fitz.Matrix(scale,scale)).save(out)
with fitz.open('Gym-Log-Carbon.pdf') as doc:
    for idx,p in enumerate(doc):
        assert all(1<=int(x['page'])<=len(doc) for x in p.get_links())
        if idx<14:p.get_pixmap().save(f'../../scratch/screen{idx}.png')

# Optional motion board with one loop in each view.
import sys
if '--motion' in sys.argv:
    import subprocess, io
    work=Path('../../scratch/motion')
    work.mkdir(exist_ok=True)
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i','Chest-press.mp4','-vsync','0','-start_number','0',str(work/'%03d.png')],check=True)
    for i in range(144):
        frame=i%72
        still=str(work/f'{frame:03d}.png')
        pdf=io.BytesIO()
        C=canvas.Canvas(pdf,pagesize=(W,H))
        (active if i<72 else guide)()
        C.showPage();C.save()
        with fitz.open(stream=pdf.getvalue(),filetype='pdf') as doc:
            doc[0].get_pixmap().save(str(work/f'middle{i:03d}.png'))
    subprocess.run(['ffmpeg','-loglevel','error','-y','-loop','1','-framerate','24','-i','../../scratch/overview.png','-framerate','24','-i',str(work/'middle%03d.png'),'-filter_complex','[0]pad=1360:964:0:0:color=0xe8e8e5,format=rgb24[base];[1]crop=393:754:0:57[mid];[base][mid]overlay=483:113:format=rgb:eof_action=repeat,format=yuv420p[out]','-map','[out]','-frames:v','144','-pix_fmt','yuv420p','-c:v','libx264','-crf','16','Gym-Log-Carbon.mp4'],check=True)
