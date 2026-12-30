"""Film a single proposed interaction. Use the 3D animation projected at 16 fps."""
import draw as ui
from draw import *
import subprocess
def screen(fn,scale):
    buf=io.BytesIO();ui.C=canvas.Canvas(buf,pagesize=(402,874))
    fn()
    ui.C.showPage();ui.C.save()
    with fitz.open(stream=buf.getvalue(),filetype='pdf') as doc:
        return doc[0].get_pixmap(matrix=fitz.Matrix(scale,scale))
def tap(X,Y,v):
    if 0<=v<8:
        c=ui.C
        c.saveState()
        c.setFillColor(col('#C3D8F1'));c.setStrokeColor(col(white))
        c.setLineWidth(1.4);c.setFillAlpha(.4*(1-v/8));c.setStrokeAlpha(.85*(1-v/8))
        c.circle(X,H-Y,13+2.5*v,stroke=1,fill=1)
        c.restoreState()
ui.board=True
palette(True)
scale=2
cache={}
def active(f):
    ui.frame=f
    workout(90 if f<35 else 95,10)
    tap(173,625,f-32)
    tap(181,784,f-73)
def timer(f):
    ui.frame=f
    remain=90-(f-78)//16
    rest(sec=remain)
def pix(fn,i):
    key=(fn,i%48,i>=35) if fn==active else (fn,(i-78)//16)
    if key not in cache:cache[key]=screen(lambda:fn(i),scale)
    return cache[key]
pipe=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','804x1748','-r','16','-i','-','-pix_fmt','yuv420p','-codec:v','libx264','-threads','3','-preset','veryfast','-crf','15','-movflags','+faststart','Gym-Log-Motion.mp4'],stdin=subprocess.PIPE)
for i in range(144):
    if i in range(78,86):
        def transition():
            frac=1-((86-i)/8)**3
            active(i)
            c=ui.C
            c.saveState();c.translate(0,-H*(1-frac))
            timer(i);c.restoreState()
        shot=screen(transition,scale)
    else:
        shot=pix(active if i<78 else timer,i)
    pipe.stdin.write(shot.samples)
pipe.stdin.close()
assert pipe.wait()==0
