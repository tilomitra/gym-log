"""Review artboards and PDF destinations. No app code."""
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics as fm
from reportlab.pdfbase.ttfonts import TTFont
from pathlib import Path as File
from math import pi,cos,sin,sqrt
import io,sys,os,fitz,random
sys.path.insert(0,'..')
from fonts import fontfile,sources
for face in sources:fm.registerFont(TTFont(face,fontfile(face)))
anton=File('../.fonts/anton.ttf')
if not anton.exists():
    import urllib.request
    urllib.request.urlretrieve('https://fonts.gstatic.com/s/anton/v27/1Ptgg87LROyAm0K0.ttf',anton)
fm.registerFont(TTFont('display',str(anton)))
W,H=402,874
work=File('../../../scratch/v3')
white='#FFFFFF'; black='#0B0C0D'; red='#F63832'
dark=True;board=False;frame=None
def palette(d):
    global dark,bg,fg,sub,low,sheet,rule,chip,accent,tone,green,raised,photo
    dark=d
    if dark:
        bg,fg,sub,low,sheet,rule,chip,accent,tone,green,raised,photo=('#0C0D0F','#FCFCFD','#B6B7BC','#96999F','#191A1D','#2C2D31','#28292D','#FF5149','#3A2022','#8CE3BE','#333438','#23252B')
    else:
        bg,fg,sub,low,sheet,rule,chip,accent,tone,green,raised,photo=('#FFFFFF','#101113','#56595E','#696C72','#F4F5F6','#E7E8EB','#EBECEE','#D72722','#FFECE9','#067751','#FFFFFF','#E9EBED')
palette(True)
def col(c):return HexColor(c)
def rect(x,y,w,h,r=0,c=None,stroke=None,lw=1):
    C.setFillColor(col(c or fg));C.setLineWidth(lw)
    if stroke:C.setStrokeColor(col(stroke))
    C.roundRect(x,H-y-h,w,h,r,stroke=int(bool(stroke)),fill=1)
def circ(x,y,r,c=None):
    C.setFillColor(col(c or fg));C.circle(x,H-y,r,stroke=0,fill=1)
def width(t,size,font,track=0):return fm.stringWidth(str(t),font,size)+track*(len(str(t))-1)
def txt(x,y,t,size=15,font='medium',c=None,a='l',track=-.25):
    t=str(t)
    x-={'l':0,'c':.5,'r':1}[a]*width(t,size,font,track)
    C.setFillColor(col(c or fg));tt=C.beginText(x,H-y);tt.setFont(font,size)
    tt.setCharSpace(track);tt.textOut(t);tt.setCharSpace(0);C.drawText(tt)
def big(x,y,t,size=40,c=None,a='l',track=-.55):
    txt(x,y,t.upper(),size,'display',c,a,track)
def micro(x,y,t,c=None,a='l',s=10.6):
    txt(x,y,t.upper(),s,'bold',c or sub,a,1.15)
def section(x,y,t):txt(x,y,t,21,'bold',track=-.9)
def path(pts,c=None,lw=1.75,fill=False):
    p=C.beginPath();p.moveTo(pts[0][0],H-pts[0][1])
    for x,y in pts[1:]:p.lineTo(x,H-y)
    C.setLineCap(1);C.setLineJoin(1);C.setLineWidth(lw)
    if fill:p.close();C.setFillColor(col(c or fg))
    else:C.setStrokeColor(col(c or fg))
    C.drawPath(p,stroke=int(not fill),fill=int(fill))
def ln(x,y,X,z,c=None,lw=.85):path([(x,y),(X,z)],c or rule,lw)
def ring(x,y,r,c=None,w=1.8):
    C.setStrokeColor(col(c or fg));C.setLineWidth(w);C.circle(x,H-y,r,stroke=1,fill=0)
def link(x,y,w,h,page):
    if not board and page:
        key=page[1:] if page.startswith('!') else ('d' if dark else 'l')+page
        C.linkRect('',key,(x,H-y-h,x+w,H-y),relative=1,thickness=0)
def clip(x,y,w,h,r):
    C.saveState();p=C.beginPath();p.roundRect(x,H-y-h,w,h,r);C.clipPath(p,stroke=0)
def opacity(alpha):C.setFillAlpha(alpha);C.setStrokeAlpha(alpha)
def pic(name,x,y,w,h=None,r=0):
    h=h or w
    if r:clip(x,y,w,h,r)
    C.drawImage(str(work/(name+'.png')) if name not in ['plate','cover'] else ('plate.png' if name=='plate' else '../cover.png'),x,H-y-h,w,h,mask='auto')
    if r:C.restoreState()
def gradient(x,y,w,h,colors,v=True,pos=None):
    clip(x,y,w,h,0)
    C.linearGradient(x,H-y,x if v else x+w,H-y-h if v else H-y,[col(c) for c in colors],pos)
    C.restoreState()
def halo(x,y,r,c1,c2):
    clip(x-r,y-r,2*r,2*r,0);C.radialGradient(x,H-y,r,[col(c1),col(c2)]);C.restoreState()
def icon(name,x,y,s=22,c=None):
    c=c or fg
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
    if name=='sun':
        ring(0,0,4.3,c,1.8)
        for i in range(8):
            a=i*pi/4;p(7.3*cos(a),7.3*sin(a),9.8*cos(a),9.8*sin(a),w=1.7)
    if name=='moon':
        q=C.beginPath();q.moveTo(8,H-4);q.curveTo(-1,H-15,-16,H-1,-5,H+8);q.curveTo(-6,H,1,H-4,8,H-4)
        C.setStrokeColor(col(c));C.setLineWidth(1.8);C.drawPath(q)
    if name=='swap':
        p(-9,-4,8,-4,4,-8);p(9,4,-8,4,-4,8)
    if name=='expand':
        for j in [-1,1]:
            p(3*j,-8,8*j,-8,8*j,-3);p(3*j,8,8*j,8,8*j,3)
    if name=='pause':
        for i in [-1,1]:rect(i*3.8-1.9,-6.5,3.8,13,1.4,c)
    if name=='list':
        for i in [-6,0,6]:p(-3,i,9,i,w=1.75);circ(-8,i,1.35,c)
    if name=='close':p(-5,-5,5,5);p(5,-5,-5,5)
    if name=='seat':p(-4,6,-4,9);p(6,6,6,9);p(-8,-8,-6,4,8,4,w=3);p(-3,0,7,0,w=2)
    if name=='up':p(-6,6,6,-6);p(-4,-6,6,-6,6,4)
    if name=='share':
        p(-4,-5,0,-9,4,-5);p(0,-9,0,3);p(-5,-2,-8,-2,-8,9,8,9,8,-2,5,-2)
    if name=='bolt':path([(2,-11),(-8,2),(-1,2),(-2,11),(8,-3),(1,-3)],c,fill=True)
    C.restoreState()
def roundbtn(x,y,ic,dest=None,base=None,color=None,s=20,r=21):
    circ(x,y,r,base or sheet);icon(ic,x,y,s,color);link(x-22,y-22,44,44,dest)
def action(y,label,dest,x=22,w=358,ic='arrow',color=red,tc=white):
    rect(x,y,w,59,29.5,color)
    ww=width(label,17,'bold',-.43)
    off=14 if ic else 0
    txt(x+w/2-off,y+35.5,label,17,'bold',tc,'c',-.43)
    if ic:icon(ic,x+w/2+ww/2+6,y+29.5,21,tc)
    link(x,y,w,59,dest)
def status(color=None):
    c=color or fg
    txt(54,32,'9:41',15,'bold',c,'c',-.4)
    rect(145,11,112,31,16,'#000000')
    for i in range(4):rect(293+i*4.6,32-(4+i*2.4),3.2,4+i*2.4,1,c)
    for i in (4.6,8.2):
        C.setLineCap(1);C.setStrokeColor(col(c));C.setLineWidth(2.1);C.arc(323-i,H-32-i,323+i,H-32+i,46,88)
    circ(323,31,1.5,c);rect(339,22,22,10,3,'#838387');rect(340,23,20,8,2,black if c==white or dark else white);rect(341,24,18,6,1.7,c);rect(362,25,1.5,4,.7,c)
def bar():rect(135,860,132,5,2.5,fg)
def reset():
    rect(0,0,W,H,0,bg);status();bar()
def mark(x,y,c=None,k=1):
    for j in range(3):
        X=x+8*k*j
        path([(X,y+8*k),(X+6.7*k,y-8*k),(X+12.6*k,y-8*k),(X+5.9*k,y+8*k)],c or accent,fill=True)
def nav(which=0):
    rect(0,785,W,89,0,bg);ln(0,785,W,785)
    for i,(n,ic,dest) in enumerate([('Train','db','home'),('Progress','chart','progress'),('History','history','history')]):
        x=71+130*i
        color=accent if which==i else low
        if i==which:rect(x-19,784,38,2.5,1.25,accent)
        icon(ic,x,808,25,color)
        txt(x,836,n,12,'bold' if which==i else 'medium',color,'c',-.25)
        link(x-58,786,116,62,dest)
    bar()
def branding(onPhoto=False):
    c=white if onPhoto else fg
    mark(22,81,red,1.03);big(58,92,'GYM LOG',25,c,track=-.25)
    for i,ic in enumerate(['sun' if dark else 'moon','sliders']):
        X=311+48*i
        if onPhoto:
            C.saveState();C.setFillColor(col('#111213'));opacity(.58);C.circle(X,H-81,20,stroke=0,fill=1);C.restoreState()
            C.saveState();C.setStrokeColor(col(white));C.setLineWidth(.75);opacity(.26);C.circle(X,H-81,20,stroke=1,fill=0);C.restoreState()
        else:circ(X,81,20,sheet)
        icon(ic,X,81,20,c)
        link(X-22,58,44,46,('!lhome' if dark else '!dhome') if not i else 'settings')
def imageShade(x,y,w,h):
    clip(x,y,w,h,0);C.setBlendMode('Multiply')
    gradient(x,y,w,h,['#D5D5D5','#FFFFFF','#DDDDDD','#363636','#030303'],True,[0,.24,.42,.76,1])
    gradient(x,y,w,h,['#393939','#F6F6F6','#FFFFFF'],False,[0,.6,1])
    C.restoreState()
def home(alt=False):
    reset()
    if dark:
        clip(0,0,W,431,0)
        pic('cover' if alt else 'plate',0 if alt else -14,0,510 if not alt else 770,444 if alt else 510)
        imageShade(0,0,W,431)
        C.restoreState()
        status(white);branding(True)
        top=0
    else:
        branding();top=4
        clip(17,118,368,304,22)
        pic('cover' if alt else 'plate',17,83,540 if alt else 409,314 if alt else 409)
        imageShade(17,118,368,304)
        C.restoreState()
    x=22 if dark else 34
    rect(x,200+top,22,3,1,red);micro(x+31,205+top,'Today’s workout',white)
    big(x-1,286+top,'Full Body B' if alt else 'Full Body A',69 if dark else 66,white,track=-1.12)
    icon('clock',x+9,315,18,white)
    txt(x+25,320,'45 min',14,'semibold',white);circ(x+84,315,1.45,'#C2C3C8')
    icon('db',x+106,315,19,white);txt(x+123,320,'7 exercises',14,'semibold',white)
    action(346,'Start workout','legB' if alt else 'first',x,W-2*x-68,ic='play',color=red if dark else white,tc=white if dark else black)
    roundbtn(W-x-28,375,'swap','plans','#2C2C2F',white,23,28)
    section(22,464,'This week');txt(380,463,'2 of 3 workouts',14,'semibold',sub,'r',-.28)
    for i,d in enumerate(['M','T','W','T','F','S','S']):
        X=43+i*52.7
        isNow=i==4;done=i in (0,2)
        txt(X,495,d,11.5,'bold',accent if isNow else low,'c',0)
        if done:circ(X,524,18.5,fg);icon('check',X,524,21,bg)
        else:
            if isNow:ring(X,524,18,accent,1.8)
            txt(X,529,20+i,15,'bold' if isNow else 'medium',accent if isNow else sub,'c')
    link(18,435,368,112,'history')
    section(22,590,'In this workout');txt(360,589,'See all',14,'semibold',sub,'r');icon('right',373,584,17,sub)
    link(253,560,130,50,'routineB' if alt else 'routine')
    for i,k in enumerate((B if alt else A)[:2]):row(k,603+i*82,True)
    nav()
names={'press':'Chest press','leg':'Leg press','row':'Seated row','ham':'Leg curl','shoulder':'Shoulder press','curl':'Dumbbell curl','crunch':'Ab crunch','lat':'Lat pulldown','incline':'Incline press','hip':'Hip thrust','dip':'Triceps dip','fly':'Dumbbell reverse fly','calf':'Calf raise'}
A=['press','leg','row','ham','shoulder','curl','crunch']
B=['leg','lat','incline','hip','dip','fly','calf']
def row(k,y,short=False):
    size=65 if short else 59
    rect(22,y+7,size,size,13,photo)
    pic(k,22,y+7,size)
    txt(102,y+34,names[k],16.5,'bold',track=-.55)
    txt(102,y+55,('Dumbbell' if k in ['curl','fly'] else 'Machine')+'   ·   3 × 8–12',13.5,'medium',sub)
    icon('right',369,y+38,21,low)
    link(17,y,364,75,'guide' if k=='press' else 'leg' if k=='leg' else k+'guide')
def liveHeader(count=1,stamp='04:32',alt=False):
    roundbtn(42,80,'down','home')
    txt(76,86,'Full Body B' if alt else 'Full Body A',16,'bold',track=-.45)
    circ(211,80,3.7,accent);txt(223,85,stamp,15,'semibold',sub,track=-.4)
    rect(301,60,79,41,20.5,chip);txt(340,86,'Finish',14,'bold',fg,'c');link(298,58,86,45,'summary')
    for i in range(7):rect(22+i*51.8,117,47,4,2,accent if i==count-1 else fg if i<count-1 else rule)
def equipment(k,x,y,size,animate=False):
    C.saveState()
    C.setFillColor(col(black));opacity(.23 if dark else .12)
    C.ellipse(x+.115*size,H-y-size*.984,x+.905*size,H-y-size*.887,stroke=0,fill=1)
    C.restoreState()
    name=('p%02d'%(24-abs(24-frame%48))) if k=='press' and animate and frame!=None else k
    pic(name,x,y,size)
def workout(wt=95,reps=10,leg=False,n=3,alt=False):
    reset()
    if dark:
        gradient(0,123,W,334,[bg,'#202124','#25262B'],True,[0,.72,1])
    else:
        gradient(0,124,W,332,[white,'#EEEFF1'],True)
    liveHeader(2 if leg and not alt else 1,'06:02' if leg and not alt else ['00:18','02:23','04:32'][n-1],alt)
    big(21,186,'Leg press' if leg else 'Chest press',44)
    roundbtn(357,168,'swap','routine',sheet if dark else chip,fg)
    icon('seat',31,211,18,sub);txt(47,216,'Seat 4' if not leg else 'Seat 2',14,'semibold',sub)
    circ(105,210,1.5,low);txt(118,216,'8–12 reps',14,'medium',sub)
    equipment('leg' if leg else 'press',92,220,221,True)
    gid='legguide' if leg else 'guide'+str(n)
    roundbtn(356,400,'expand',gid,chip if dark else white,fg,21,22)
    link(75,203,246,229,gid)
    rect(0,447,W,455,29,bg if not dark else '#101113')
    for i in range(3):
        X=22+122*i;chosen=i==n-1
        if chosen:
            rect(X,469,114,58,14,tone,accent,1.2)
            micro(X+57,492,'Set '+str(i+1),accent,'c',10)
            txt(X+57,513,'Current',14,'bold',accent,'c')
        else:
            rect(X,469,114,58,14,sheet if not dark else '#242528')
            if i<n-1:icon('check',X+30,487,14,sub)
            micro(X+59,491,'Set '+str(i+1),sub,'c',9.7)
            txt(X+57,512,'—' if i>=n-1 else '200 × 10' if leg else '90 × 10',15,'semibold',fg if i<n-1 else sub,'c')
        link(X,469,114,58,('leg'+str(i+1)) if leg else ['first','second','set'][i])
    for i,v in enumerate([wt,reps]):
        x=106+190*i
        micro(x,572,'Weight (lb)' if not i else 'Reps',sub,'c',11.2)
        big(x,658,str(v),78 if v<100 else 60,fg,'c',-1.6)
        for j in [-1,1]:
            dest=None
            if not leg:
                Wt=wt+(5*j if i==0 else 0);Rp=reps+(j if i else 0)
                if n==3 and 90<=Wt<=100 and 9<=Rp<=11:dest=key(Wt,Rp)
                elif n<3 and 85<=Wt<=95 and 9<=Rp<=11:dest=early(n,Wt,Rp)
            roundbtn(x+67*j,625,'plus' if j>0 else 'minus',dest,chip,fg,24,21)
    ln(201,562,201,671,rule)
    if not leg:
        icon('history',67,710,18,sub)
        txt(84,715,'Last time',14,'medium',sub)
        txt(154,715,'90 lb × 10',14,'bold')
        rect(259,693,83,34,17,chip)
        txt(300,715,'Match',14,'bold',fg,'c');link(250,687,99,46,key(90,10) if n==3 else early(n,90,10))
    else:txt(201,715,'Last time   200 lb × 10',15,'semibold',sub,'c')
    dest=('leg'+str(n+1) if n<3 else 'summary') if leg else 'rest'+str(wt)+'x'+str(reps) if n==3 else 'break'+str(n)+'x'+str(wt)+'x'+str(reps)
    action(752,'Log set '+str(n),dest,ic='check')
    icon('timer',141,834,16,sub);txt(157,839,'Auto rest · 1:30',12.5,'medium',sub)
    bar()
def early(n,w,r):return ['first','second'][n-1] if w==90 and r==10 else f'e{n}x{w}x{r}'
def key(w,r):return 'set' if (w,r)==(95,10) else 'set'+str(w)+'x'+str(r)
def boardPNG(pages,name,scale=1):
    global board,C
    board=True
    stream=io.BytesIO()
    w=len(pages)*450+24
    C=canvas.Canvas(stream,pagesize=(w,984))
    rect(0,-110,w,984,0,'#E6E7EA')
    for i,(fn,d) in enumerate(pages):
        C.saveState();C.translate(36+i*450,55)
        palette(d)
        for j in range(23):
            r=22-j*.72;C.saveState();C.setFillColor(col('#202128'));opacity(.0035+j*.0009);C.roundRect(-r,-r-13,W+2*r,H+2*r,51+r,stroke=0,fill=1);C.restoreState()
        for u,c in [(8,'#525457'),(7,'#ACADAE'),(5.7,'#151517'),(4.2,'#020203')]:
            rect(-u,-u,W+2*u,H+2*u,48+u,c)
        clip(0,0,W,H,48);fn();C.restoreState();C.restoreState()
    C.showPage();C.save()
    with fitz.open(stream=stream.getvalue(),filetype='pdf') as doc:
        doc[0].get_pixmap(matrix=fitz.Matrix(scale,scale)).save(str(name)+'.png')
    board=False
def dial(x,y,left=68,paused=False):
    f=left/90
    for i in range(120):
        a=-pi/2+2*pi*(i+.5)/120
        dx=cos(a);dy=sin(a);l=126 if i%10 else 120
        strong=i/120<f
        color=accent if strong else ('#34353A' if dark else '#DADDE0')
        ln(x+dx*l,y+dy*l,x+dx*141,y+dy*141,color,3.5 if strong else 3)
    micro(x,y-64,'Paused' if paused else 'Rest',sub,'c',12)
    big(x,y+39,'%d:%02d'%(left//60,left%60),97,fg,'c',-2.5)
    icon('play' if paused else 'pause',x,y+79,22)
def rest(w=95,r=10,leg=False,sec=68,paused=False,n=3):
    reset();liveHeader(2 if leg else 1,'06:44' if leg else ('04:%02d'%(32+90-sec)) if sec>=63 else '05:09')
    rec=w>90 and not leg
    if rec:pic('award',28,144,64)
    else:
        circ(61,176,23,chip);icon('check',61,176,24)
    txt(106,172,'New max weight' if rec else 'Set saved',18,'bold',track=-.65)
    txt(106,195,('Leg press' if leg else 'Chest press')+f'  ·  {w} lb × {r}',14,'medium',sub)
    txt(376,185,'Undo',14,'semibold',accent,'r');link(322,149,60,53,'leg' if leg else key(w,r) if n==3 else early(n,w,r))
    dial(201,377,sec,paused)
    if n==3:link(100,275,202,202,'pause' if not paused else 'rest95x10')
    for j in (-1,1):
        x=201+j*62
        rect(x-48,538,96,45,22,chip)
        txt(x,566,'−15 s' if j==-1 else '+15 s',16,'semibold',fg,'c')
        if n==3:link(x-48,538,96,45,'minus' if j<0 and sec==68 else 'plus' if j==1 and sec==68 else 'rest95x10')
    ln(22,610,380,610)
    micro(23,646,'Next set' if n<3 else 'Up next')
    icon('swap',363,642,20,sub);link(322,617,60,46,'routine')
    rect(22,664,74,74,14,photo);pic('leg' if n==3 else 'press',22,664,74)
    txt(111,691,'Leg press' if n==3 else 'Chest press',21,'bold',track=-.84)
    txt(111,718,'Set 1 of 3   ·   200 lb × 10' if n==3 else 'Set '+str(n+1)+' of 3   ·   90 lb × 10',14,'medium',sub)
    link(22,662,293,80,'legguide' if n==3 else 'guide'+str(n+1))
    action(765,'Skip rest',['second','set90x10','leg'][n-1],ic='arrow',color=fg,tc=bg)
    bar()
def progressHeader(tab=0):
    reset()
    big(21,107,'Progress',48)
    roundbtn(359,85,'calendar','history')
    for i,(x,n,d) in enumerate([(22,'Strength','progress'),(152,'Volume','volume'),(274,'Muscles','muscles')]):
        txt(x,154,n,16,'bold' if i==tab else 'semibold',fg if i==tab else low,track=-.5)
        link(x-12,125,123,50,d)
    ln(22,171,380,171)
    x=[22,152,274][tab]
    rect(x,169,[67,58,61][tab],3,1.5,accent)
def chart(vals,labels,volume=False,sel=1):
    colors=('#5C2122',bg) if dark else ('#FFD5D3',bg)
    high,lowV=labels[0],labels[-1];right=340
    pts=[(36+i*(right-36)/(len(vals)-1),342+143*(high-v)/(high-lowV)) for i,v in enumerate(vals)]
    for i,v in enumerate(labels):
        y=342+143*i/3
        C.saveState();C.setDash(2,4);ln(24,y,345,y,rule,.95);C.restoreState()
        txt(379,y+4,str(v) + ('k' if volume else ''),11.5,'medium',low,'r')
    if not volume:
        p=C.beginPath();p.moveTo(pts[0][0],H-pts[0][1])
        for a,b in zip(pts,pts[1:]):
            x1,y1=a;x2,y2=b;k=(x2-x1)*.42
            p.curveTo(x1+k,H-y1,x2-k,H-y2,x2,H-y2)
        C.saveState()
        p.lineTo(right,H-492);p.lineTo(36,H-492);p.close()
        C.clipPath(p,stroke=0)
        C.linearGradient(0,H-340,0,H-492,[col(c) for c in colors]);C.restoreState()
        p=C.beginPath();p.moveTo(pts[0][0],H-pts[0][1])
        for a,b in zip(pts,pts[1:]):
            x1,y1=a;x2,y2=b;k=(x2-x1)*.42
            p.curveTo(x1+k,H-y1,x2-k,H-y2,x2,H-y2)
        C.setStrokeColor(col(accent));C.setLineWidth(3.2);C.drawPath(p,stroke=1,fill=0)
        for x,y in pts[:-1]:circ(x,y,3.8,accent);circ(x,y,1.8,bg)
        x,y=pts[-1];circ(x,y,11,tone);circ(x,y,6.3,accent);circ(x,y,3.2,white)
    else:
        for i,(x,y) in enumerate(pts):
            rect(x-12,y,24,486-y,6,accent if i==len(pts)-1 else ('#74767D' if dark else '#9C9FA5'))
    dates=[['Sep 26','Oct 3','Oct 10','Oct 17','Oct 24'],['Sep 5','Sep 19','Oct 3','Oct 17','Oct 24']][sel==1]
    for i,t in enumerate(dates):txt(pts[i if not sel else [0,2,4,6,7][i]][0],511,t,10.8,'medium',sub,'c',-.2)
    for i,(t,d) in enumerate([('4 weeks','short'),('8 weeks','progress'),('12 weeks','long')]):
        X=22+120*i
        if i==sel:rect(X,532,116,41,20.5,fg)
        txt(X+58,558,t,13.5,'semibold',bg if i==sel else sub,'c')
        link(X,529,116,48,d if not volume else 'vol'+str(i))
def progress(vol=False,sel=1,k='press'):
    progressHeader(1 if vol else 0)
    data={'press':[70,75,70,75,75,80,80,85,80,85,90,95],'leg':[160,160,165,165,170,175,180,175,185,190,195,200],'curl':[10,10,10,15,15,15,17.5,20,20,22.5,25,25]}
    vals=[21.5,23.4,22,24.5,24.2,26,28,27.6,30,28.4,29,32.4] if vol else data[k]
    vals=vals[-[5,8,12][sel]:]
    txt(22,214,'Weekly volume' if vol else names[k],18,'bold',track=-.65)
    if not vol:
        icon('down',22+width(names[k],18,'bold',-.65)+18,208,20)
        link(16,183,210,45,'records')
    txt(380,213,'All exercises' if vol else 'Max weight',13.8,'medium',sub,'r')
    value='32,400' if vol else str(vals[-1])
    big(20,293,value,74)
    txt(30+width(value,74,'display',-.55),293,'lb',22,'bold',sub)
    delta=(vals[-1]-vals[0])*(1000 if vol else 1)
    gain=f'+{int(round(delta)):,} lb' if delta%1==0 or vol else f'+{delta} lb'
    X=380-width(gain,16,'bold')-43
    icon('trend',X+12,266,21,green);txt(380,272,gain,16,'bold',green,'r')
    txt(380,294,'in '+str([4,8,12][sel])+' weeks',13,'medium',sub,'r')
    if vol:labels=[36,24,12,0]
    else:labels={'press':[100,90,80,70],'leg':[210,190,170,150],'curl':[30,20,10,0]}[k]
    chart(vals,labels,vol,sel)
    if sel==2:
        rect(14,494,371,24,0,bg)
        for i,t in enumerate(['Aug 8','Aug 29','Sep 19','Oct 10','Oct 24']):txt([36,119,202,285,340][i],511,t,11,'medium',sub,'c')
    ln(22,594,380,594)
    section(22,634,'This week' if vol else 'Personal bests')
    txt(360,633,'History' if vol else 'See all',14,'semibold',sub,'r');icon('right',373,628,17,sub);link(276,606,110,44,'history' if vol else 'records')
    if not vol:
        for i,(name,n,key2) in enumerate([('Chest press','95 lb','press'),('Leg press','200 lb','leg')]):
            y=675+66*i
            if i==0:pic('award',20,y-25,50)
            else:rect(22,y-22,44,44,12,photo);pic('leg',22,y-22,44)
            txt(81,y+1,name,16,'bold',track=-.52)
            txt(81,y+20,'Oct 24  ·  10 reps' if i==0 else 'Oct 20  ·  10 reps',12.5,'medium',sub)
            txt(379,y+6,n,17,'bold',fg,'r',-.6)
            link(20,y-26,360,57,'progress' if i==0 else 'legchart')
    else:
        for i,(n,val) in enumerate([('Workouts','3'),('Working sets','63'),('Time training','2h 14m')]):
            txt(22,673+i*42,n,15,'medium',sub);txt(380,673+i*42,val,16,'bold',fg,'r')
    nav(1)
def summary():
    reset()
    halo(201,236,250,'#482025' if dark else '#FFE3E1',bg)
    status();roundbtn(42,80,'close','home');roundbtn(359,80,'share','receipt')
    micro(201,86,'Full Body A',fg,'c')
    rng=random.Random(976)
    for i in range(47):
        a=rng.random()*2*pi;r=rng.uniform(110,195)
        x=201+cos(a)*r;y=233+sin(a)*r*.75
        t=rng.random()*2*pi
        if abs(x-201)<102 and abs(y-233)<103:continue
        ln(x,y,x+cos(t)*rng.uniform(1,8),y+sin(t)*rng.uniform(1,9),rng.choice([accent,sub,low,'#B33237']),rng.uniform(.9,3.2))
    pic('award',89,116,224)
    big(201,400,'Workout complete',45,fg,'c')
    txt(201,436,'3 of 3 this week. Goal reached.',17,'semibold',sub,'c',-.52)
    for i,(v,t) in enumerate([('44:18','Duration'),('21','Sets'),('10,840','Volume (lb)')]):
        X=78+i*123
        big(X,514,v,33,fg,'c')
        txt(X,539,t,13,'medium',sub,'c')
        if i<2:ln(X+61,487,X+61,540)
    rect(22,578,358,106,21,sheet)
    icon('trophy',53,610,23,accent)
    txt(77,616,'Chest press record',17,'bold',track=-.6);txt(358,616,'+5 lb',15,'bold',green,'r')
    txt(43,656,'95 lb × 10',22,'bold',track=-.92);txt(358,655,'Previous best  90 lb',13,'medium',sub,'r')
    link(21,570,363,118,'progress')
    action(721,'View progress','progress')
    txt(201,818,'Done',16,'bold',fg,'c');link(55,789,292,49,'home')
    bar()
# The map describes primary working sets. Secondary muscles aren't double counted.
def anatomy(x,y,back=False):
    C.saveState();C.translate(x,H-y);C.scale(.84,.84)
    restColor='#50545D' if dark else '#B6B8BE'
    peach='#D66661' if dark else '#FE958D'
    coral='#EF4943' if dark else '#EF514B'
    strong='#FF332B' if dark else '#D92A29'
    soft='#995452' if dark else '#FFB9B5'
    def segment(color,coords):
        p=C.beginPath();p.moveTo(coords[0],-coords[1])
        for i in range(2,len(coords),6):
            a,b,c,d,e,f=coords[i:i+6];p.curveTo(a,-b,c,-d,e,-f)
        p.close();C.setFillColor(col(color));C.setStrokeColor(col(bg));C.setLineWidth(1.15);C.drawPath(p,fill=1,stroke=1)
    for side in [-1,1]:
        C.saveState();C.scale(side,1)
        segment(restColor,[-.5,0, 10,0,14,7,13,17, 17,17,14,24,12,25, 11,30,6,35,-.5,35])
        segment(restColor,[0,37,4,37,9,32,10,31, 9,41,14,45,27,50,17,49,9,48,0,47])
        segment(coral,[28,50,42,49,49,60,48,79,44,73,36,70,31,69,32,64,32,56,28,50])
        segment(restColor,[35,71,47,76,50,81,51,96,54,102,53,109,50,111,46,99,39,92,35,71])
        segment(peach if not back else coral,[33,70,42,76,46,86,48,104,39,100,36,96,34,88,32,82,32,75,33,70])
        segment(restColor,[50,106,54,101,60,114,62,125,63,132,65,138,66,142,64,144,61,145,59,146,52,129,44,121,44,105,46,106,48,108,50,106])
        segment(restColor,[59,147,61,146,65,145,67,144,72,150,76,157,73,159,70,158,69,155,68,155,67,159,74,168,69,171,62,166,59,159,59,147])
        if not back:
            segment(peach,[1,49,9,49,20,49,26,51,31,56,31,65,31,71,23,79,5,79,1,74])
            for j in range(3):
                z=78+14*j
                segment(soft,[1,z,6,z+1,10,z+1,14-j,z-1,15-j,z+3,15-j,z+8,12-j,z+12,9,z+14,4,z+13,1,z+12])
            segment(soft,[1,120,5,121,9,120,11,119,13,124,8,136,1,145])
            segment(soft,[16,78,20,78,28,76,31,73,32,81,25,94,25,107,24,117,28,121,29,129,25,126,17,122,13,118,16,103,18,90,16,78])
            segment(restColor,[12,121,16,123,25,129,29,132,23,141,14,158,10,168,9,158,2,152,1,149])
            segment(strong,[28,133,34,150,36,177,30,194,28,203,25,205,23,204,16,187,12,171,19,153,21,145,26,137,28,133])
            segment(coral,[1,151,7,157,12,169,14,182,15,191,25,202,14,210,8,201,4,175,1,151])
            segment('#F97266' if dark else '#FC655A',[26,144,28,153,26,183,23,190,20,179,19,160,26,144])
        else:
            segment(peach,[1,47,11,47,19,48,28,51,21,60,10,68,1,89])
            segment(peach,[28,53,34,66,31,83,26,96,20,103,14,114,6,119,4,105,4,91,10,80,14,67,24,59,28,53])
            segment(restColor,[1,91,7,100,3,117,8,120,14,117,22,105,24,101,24,115,29,121,29,132,19,124,11,128,1,132])
            segment(coral,[1,134,10,128,24,127,29,134,35,141,32,152,32,156,21,161,8,161,1,153])
            segment(strong,[5,158,17,165,27,159,32,157,35,174,32,195,26,206,20,191,18,180,18,169,12,189,15,197,12,208,5,193,3,169,5,158])
        segment(restColor,[13,210,19,208,23,206,29,199,28,207,28,214,27,219,21,217,17,217,13,219])
        segment(coral if back else restColor,[13,220,16,218,23,218,27,221,32,236,30,248,25,264,23,273,23,281,24,286,22,290,17,290,15,287,16,277,14,267,10,251,8,239,9,228,13,220])
        if back:segment(strong,[18,218,25,222,23,244,19,253,11,250,9,233,13,224])
        segment(restColor,[16,287,20,291,24,288,24,287,26,293,34,298,33,303,31,306,19,304,17,302,13,301,13,296,16,287])
        C.restoreState()
    C.restoreState()
def muscles():
    progressHeader(2)
    section(22,214,'Muscle coverage');txt(380,213,'This week',14,'semibold',sub,'r')
    anatomy(110,238);anatomy(290,238,True)
    for i,(t,c) in enumerate([('Fewer sets','#AC5551' if dark else '#FFB9B5'),('More sets',accent)]):
        circ(113+i*108,517,5,c);txt(125+i*108,521,t,12.5,'medium',sub)
    ln(22,544,380,544)
    txt(22,578,'Working sets',19,'bold',track=-.7);txt(380,578,'63 total',14,'semibold',sub,'r')
    for i,(n,v) in enumerate([('Legs',21),('Back',9),('Chest',9),('Shoulders',9),('Arms',9),('Core',6)]):
        x=22+i%2*191;y=613+int(i/2)*50
        txt(x,y,n,14,'semibold');txt(x+166,y,str(v),14,'bold',fg,'r')
        rect(x,y+11,165,5,2.5,chip);rect(x,y+11,165*v/21,5,2.5,accent if v>10 else '#DF6762' if dark else '#FF827C')
    txt(22,757,'Each set counts toward its main muscle group.',12.5,'medium',sub)
    nav(1)
def simpleTop(title,dest='home'):
    reset();roundbtn(43,81,'back',dest)
    txt(201,87,title,18,'bold',fg,'c',-.65)
def routine(alt=False):
    simpleTop('Full Body B' if alt else 'Full Body A')
    micro(22,148,'7 exercises   /   21 sets   /   45 min')
    for i,k in enumerate(B if alt else A):
        y=165+79*i
        row(k,y)
        if i<6:ln(102,y+77,378,y+77)
    action(757,'Start workout','legB' if alt else 'first',ic='play')
def guide(k='press',target='set'):
    simpleTop(names[k],target if k=='press' else 'leg' if k=='leg' else 'routine')
    rect(22,125,358,340,22,photo)
    equipment(k,44,138,314,True)
    roundbtn(58,429,'play',None,black,white)
    section(22,510,'How to do it')
    groups={'press':['Set the handles at mid-chest height. Keep both feet flat.','Press forward with your back against the pad.','Bend your elbows and return slowly.'],
    'leg':['Plant both feet about shoulder-width apart.','Push through your feet without locking your knees.','Keep your hips down as you slowly lower the platform.'],
    'row':['Sit tall and brace your feet.','Draw the handle toward your lower ribs.','Reach forward without rounding your back.']}
    groups.update({'calf': ['Set the pad just above your knees and support the balls of your feet.',
              'Lift your heels and pause at the top.',
              'Lower your heels slowly through a comfortable range.'],
     'crunch': ['Secure your feet and rest your chest against the pad.',
                'Exhale and curl your ribs toward your hips.',
                'Ease back to the start with control.'],
     'curl': ['Sit tall with a weight in each hand and your palms facing forward.',
              'Keep your upper arms still as you curl.',
              'Lower slowly. Record the weight of one dumbbell.'],
     'dip': ['Sit upright with your elbows pointing back.',
             'Press the handles down while keeping your shoulders relaxed.',
             'Bend your elbows slowly to return.'],
     'fly': ['Hinge at your hips with soft knees and a neutral spine.',
             'Raise the weights out to the sides with a slight bend in your elbows.',
             'Lower without swinging. Record one dumbbell’s weight.'],
     'ham': ['Align your knees with the pivot and position the pad above your heels.',
             'Curl your heels under the seat, keeping your hips down.',
             'Return slowly without locking your knees.'],
     'hip': ['Support your upper back on the pad and center the belt over your hips.',
             'Drive through your feet until your trunk is in line with your thighs.',
             'Lower your hips without arching your back.'],
     'incline': ['Adjust the seat so the handles start near your upper chest.',
                 'Press up and forward, keeping your back against the pad.',
                 'Return with your wrists stacked over your elbows.'],
     'lat': ['Secure your thighs and grip the bar just outside shoulder width.',
             'Draw your elbows down and bring the bar toward your upper chest.',
             'Let the bar rise slowly without swinging.'],
     'shoulder': ['Start with the handles near shoulder height.',
                  'Keep your ribs down as you press overhead.',
                  'Lower with control to a comfortable depth.']})
    for i,t in enumerate(groups[k]):
        y=551+61*i
        circ(39,y,15,chip);txt(39,y+5,str(i+1),14,'bold',fg,'c')
        lines=['']
        for word in t.split():
            if width(lines[-1]+' '+word,15,'medium',-.25)>292:lines.append(word)
            else:lines[-1]=(lines[-1]+' '+word).strip()
        for l,rowText in enumerate(lines):txt(68,y+4+20*l,rowText,15,'medium')
    action(760,'Back to workout',target if k=='press' else 'leg' if k=='leg' else 'routine',color=fg,tc=bg)
def choose():
    simpleTop('Choose workout')
    for i,(name,src,detail,pg) in enumerate([('Full Body A','plate','Chest press  ·  Leg press  ·  Seated row','home'),('Full Body B','cover','Leg press  ·  Lat pulldown  ·  Incline press','B')]):
        y=132+i*233
        clip(22,y,358,213,22)
        pic(src,22,y-44,410 if not i else 490,410 if not i else 277)
        imageShade(22,y,358,213)
        big(39,y+152,name,46,white);txt(40,y+186,detail,14,'medium',white)
        C.restoreState()
        link(22,y,358,213,pg)
    rect(22,603,358,104,21,sheet);roundbtn(63,655,'plus','open',chip)
    txt(102,649,'Open workout',18,'bold');txt(102,675,'Pick your own exercises',14,'medium',sub)
    icon('right',354,655,20,sub);link(22,603,358,104,'open')
def records(openMode=False):
    simpleTop('Exercise library' if openMode else 'Personal bests','plans' if openMode else 'progress')
    micro(22,145,'Machines & dumbbells' if openMode else 'All time   /   Max weight')
    for i,(k,val) in enumerate([('press',95),('leg',200),('curl',25),('row',105),('lat',110),('shoulder',60),('ham',90),('crunch',75)]):
        y=190+i*74
        rect(22,y-27,54,54,13,photo);pic(k,22,y-27,54)
        txt(90,y+5,names[k],16,'semibold')
        if not openMode:txt(346,y+5,str(val)+' lb',15,'bold',fg,'r')
        icon('plus' if openMode else 'right',370,y,19,sub)
        dest={'press':'progress','leg':'legchart','curl':'curlchart'}.get(k,k+'guide') if not openMode else 'set' if k=='press' else 'leg' if k=='leg' else k+'guide'
        link(18,y-32,364,65,dest)
    nav(0 if openMode else 1)
def history():
    reset();big(21,108,'History',48);roundbtn(358,85,'calendar','progress')
    txt(22,162,'October 2025',21,'bold',track=-.78)
    for i,(day,no,name,tm,vol) in enumerate([('Fri',24,'Full Body A','44 min','10,840'),('Wed',22,'Full Body B','46 min','11,040'),('Mon',20,'Full Body A','44 min','10,520'),('Fri',17,'Full Body B','43 min','10,150'),('Wed',15,'Full Body A','47 min','10,730'),('Mon',13,'Full Body B','45 min','8,120')]):
        y=226+i*97
        txt(49,y-8,day.upper(),11,'bold',accent if not i else sub,'c',.9)
        big(49,y+23,str(no),28,accent if not i else fg,'c')
        ln(90,y-24,90,y+24)
        txt(112,y-3,name,18,'bold',track=-.55);txt(112,y+21,tm+'   ·   21 sets   ·   '+vol+' lb',13,'medium',sub)
        if not i:pic('award',270,y-24,31)
        icon('right',369,y,20,low)
        ln(22,y+48,380,y+48)
        link(19,y-43,362,88,'summary' if not i else 'routineB' if name[-1]=='B' else 'routine')
    nav(2)
def settings():
    simpleTop('Settings');section(22,159,'Appearance')
    for i,name in enumerate(['Light','Dark','System']):
        y=213+i*68
        icon(['sun','moon','sliders'][i],42,y,22)
        txt(77,y+5,name,17,'semibold')
        if i==int(dark):circ(359,y,12,accent);icon('check',359,y,17,white)
        ln(22,y+34,378,y+34)
        link(20,y-28,362,56,'!lhome' if i==0 else '!dhome' if i==1 else 'home')
    section(22,445,'Training')
    for i,(t,v) in enumerate([('Weekly goal','3 workouts'),('Auto rest','1:30'),('Weight unit','Pounds'),('Weight increment','5 lb')]):
        y=496+61*i;txt(22,y,t,16,'medium');txt(375,y,v,16,'semibold',sub,'r');ln(22,y+23,378,y+23)
    action(752,'Done','home',ic='check',color=fg,tc=bg)
def log():
    simpleTop('Chest press','set')
    big(22,203,'Set history',42);micro(22,245,'Today')
    for i,(w,r) in enumerate([(90,12),(90,10),(95,10)]):
        y=300+i*87
        rect(22,y-35,358,75,14,tone if i==2 else sheet)
        txt(44,y+8,'Set '+str(i+1),16,'semibold')
        txt(298,y+8,f'{w} lb × {r}',18,'bold',fg,'r')
        icon('check' if i!=2 else 'right',347,y+2,22)
        link(22,y-35,358,75,'set')
    action(748,'Back to workout','set')
def receipt():
    simpleTop('Workout card','summary')
    clip(24,141,354,530,24);pic('plate',24,141,530,530);imageShade(24,141,354,530)
    mark(46,183,red);big(80,194,'Gym Log',26,white)
    big(43,450,'Full Body A',62,white)
    txt(46,491,'Friday, October 24',17,'semibold',white)
    ln(46,544,354,544,'#6C6C70')
    for i,(n,t) in enumerate([('44:18','Time'),('21','Sets'),('10,840','Volume (lb)')]):
        X=[83,186,295][i];big(X,604,n,31,white,'c');micro(X,629,t,white,'c',9.4)
    C.restoreState();action(747,'Done','summary',ic='check')
def reviewPDF():
    global C,board
    board=False
    C=canvas.Canvas('Gym-Log-Prototype.pdf',pagesize=(W,H),pageCompression=1)
    C.setTitle('Gym Log  /  Design review')
    C.setAuthor('Gym Log')
    idx=[]
    def add(k,fn,*args):
        tag=('d' if dark else 'l')+k
        assert tag not in idx
        C.bookmarkPage(tag,fit='Fit')
        if k in ['home','first','set','rest95x10','summary','progress','volume','muscles','history']:
            label={'home':'Train','first':'Workout','set':'Last set','rest95x10':'Rest','summary':'Workout complete','progress':'Strength','volume':'Volume','muscles':'Muscle coverage','history':'History'}[k]
            C.addOutlineEntry(('Dark' if dark else 'Light')+'  /  '+label,tag,level=0)
        idx.append(tag);fn(*args);C.showPage()
    for d in [True,False]:
        palette(d)
        add('home',home);add('first',workout,90,10,False,1);add('set',workout)
        add('rest95x10',rest);add('summary',summary);add('progress',progress);add('volume',progress,True);add('muscles',muscles)
        add('history',history);add('guide',guide);add('routine',routine);add('plans',choose);add('settings',settings);add('receipt',receipt)
    for d in [True,False]:
        palette(d)
        add('B',home,True);add('routineB',routine,True)
        add('open',records,True);add('records',records)
        for i in range(3):
            add('vol'+str(i),progress,True,i)
            add('guide'+str(i+1),guide,'press',['first','second','set'][i])
            add('leg'+str(i+1),workout,200,10,True,i+1)
        add('short',progress,False,0);add('long',progress,False,2)
        add('legchart',progress,False,1,'leg');add('curlchart',progress,False,1,'curl')
        add('leg',workout,200,10,True,1);add('legB',workout,200,10,True,1,True)
        for k in names:
            if k!='press':add(k+'guide',guide,k)
        add('minus',rest,95,10,False,53);add('plus',rest,95,10,False,83);add('pause',rest,95,10,False,68,True)
        for w in [90,95,100]:
            for r in [9,10,11]:
                if (w,r)==(95,10):continue
                add(key(w,r),workout,w,r);add(f'rest{w}x{r}',rest,w,r)
        for n in [1,2]:
            for w in [85,90,95]:
                for r in [9,10,11]:
                    if (n,w,r)!=(1,90,10):add(early(n,w,r),workout,w,r,False,n)
                    add(f'break{n}x{w}x{r}',rest,w,r,False,68,False,n)
    C.save()
    with fitz.open('Gym-Log-Prototype.pdf') as doc:
        assert len(idx)==len(doc)
        count=0
        for p in doc:
            links=p.get_links()
            assert len(links)>0,idx[p.number]
            for l in links:assert 1<=int(l['page'])<=len(doc)
            count+=len(links)
        print(len(idx),'pages,',count,'links')
        for d in ['d','l']:
            route=[('home',135,374,'first'),('first',184,774,'break1x90x10'),('break1x90x10',112,777,'second'),('second',249,774,'break2x90x10'),('break2x90x10',182,791,'set90x10'),('set90x10',173,625,'set'),('set',182,779,'rest95x10'),('rest95x10',180,793,'leg'),('leg',343,78,'summary'),('summary',199,756,'progress'),('progress',190,150,'volume'),('volume',324,148,'muscles')]
            for k,x,y,j in route:
                link=next(l for l in doc[idx.index(d+k)].get_links() if (x,y) in l['from'])
                assert idx[int(link['page'])-1]==d+j,k
        for k in ['dhome','dset','dfirst','lrest95x10','dprogress','dsummary','lmuscles','dleg','lguide','dplans','dhistory','dreceipt','dcurlchart','lshort','dlong','lvol0']:
            doc[idx.index(k)].get_pixmap().save(str(work/(k+'.png')))
        (work/'index.txt').write_text('\n'.join(idx))
if __name__=='__main__':
    reviewPDF()
    for name,states in [('Training',[(home,True),(workout,True),(rest,True)]),('Light',[(home,False),(workout,False),(rest,False)]),('Results',[(progress,True),(muscles,True),(summary,True)]),('Light-Results',[(progress,False),(muscles,False),(summary,False)])]:
        boardPNG(states,'Gym-Log-'+name,2)
        boardPNG(states,work/name,1)
