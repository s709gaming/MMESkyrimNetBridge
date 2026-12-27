"""Original 1920-reference artwork. SkyUI calls methods on the named widget clip."""
from pathlib import Path
import sys
from movie import (FRAME, STOP, add, call, div, eq, function, get, lt, math,
                   movie, mul, place, run, setprop, shape, sprite, sub, tag, var, when)

def box(x,y,w,h):
    return [(x,y),(x+w,y),(x+w,y+h),(x,y+h)]

def art():
    rim=[]
    for width,height,color in [(210,12,0x080706),(208,11,0x98958c),(205,9,0x171514)]:
        a=width-15
        rim.append((color,[(-width,0),(-a,-height),(a,-height),(width,0),(a,height),(-a,height)]))
    for side in (-1,1):
        for x in (186,192):
            rim.append((0xaaa69e,[(side*(x+10),0),(side*x,-8),(side*x,-6),
                                  (side*(x+7),0),(side*x,6),(side*x,8)]))
    rim.append((0x292724,box(-180,-9,360,18)))
    fill=[]
    for x in range(-180,180,4):
        tone=255-round(abs(x+2)*.43)
        for y,h,shade in [(-9,1,-50),(-8,2,15),(-6,12,0),(6,2,-18),(8,1,-50)]:
            fill.append((min(255,tone+shade)*0x010101,box(x,y,4,h)))
    return shape(1,rim)+shape(2,fill)+sprite(3,place(2,1)+FRAME)

me=var('this')
def read(k): return get(me,k)
def put(k,v): return setprop(me,k,v)
def method(k,args,body): return put(k,function(args,body))
def invoke(k,*args): return run(me,k,*args)
def clamp(n,low,high): return math('min',high,math('max',low,n))

def label():
    # Four dark offset copies keep the number legible across the moving edges.
    code=b''
    for i,(x,y) in enumerate([(-1,0),(1,0),(0,-1),(0,1),(0,0)]):
        name='num'+str(i)
        field=read(name)
        code+=run(me,'createTextField',name,20+i,x-65,y-12,130,26)
        code+=setprop(field,'selectable',False)
        code+=setprop(field,'autoSize','center')
        code+=setprop(field,'html',True)
    return code

def draw():
    v=read('value')
    digits=math('round',v)
    code=setprop(read('milk'),'_xscale',clamp(v,0,100))
    code+=put('shown',digits)
    code+=when(lt(0,v),put('shown',math('max',1,digits)))
    code+=when(lt(v,100),put('shown',math('min',99,read('shown'))))
    code+=when(lt(100,v),put('shown',math('max',101,digits)))
    code+=put('caption',add(read('shown'),'%'))
    code+=when(lt(9999,v),put('caption','9999%+'))
    code+=when(eq(read('numbers'),0),put('caption',''))
    text=b''
    for i in range(5):
        field=read('num'+str(i))
        color='#ffffff' if i==4 else '#121111'
        style=f'<p align="center"><font face="$EverywhereMediumFont" size="16" color="{color}"><b>'
        text+=setprop(field,'htmlText',add(add(style,read('caption')),'</b></font></p>'))
    text+=put('oldCaption',read('caption'))
    return code+when(eq(read('oldCaption'),read('caption'))+b'\x12',text)

def logic():
    # SkyUI supplies symmetric horizontal safe bounds. The vertical origin
    # follows the compass near the edge, not the inset subtitle safe zone.
    code=put('_visible',False)+put('center',640)+put('heightRef',720)+label()
    metrics=var('metrics')
    midpoint=lambda a,b:div(add(get(metrics,a),get(metrics,b)),2)
    code+=method('setHudMetrics',['metrics'],
                 when(lt(0,get(metrics,'hMax')),put('center',midpoint('hMin','hMax')))+
                 when(lt(0,get(metrics,'vMax')),put('heightRef',mul(2,midpoint('vMin','vMax')))))
    for name in ['setRootPath','setModes','setClientInfo','setHAnchor','setVAnchor',
                 'setPositionX','setPositionY','setAlpha']:
        code+=method(name,[],b'')
    code+=method('paint',[],draw())
    code+=method('showBar',['flag'],put('_visible',var('flag'))+put('onEnterFrame',None))
    # Time-based interpolation. Detach onEnterFrame when the display settles.
    diff=sub(read('goal'),read('value'))
    timer=b'\x34'
    dt=clamp(sub(timer,read('then')),1,100)
    step=sub(1,math('exp',mul(-.014,dt)))
    tick=put('value',add(read('value'),mul(diff,step)))+put('then',timer)
    tick+=when(lt(math('abs',diff),.05),put('value',read('goal'))+put('onEnterFrame',None))
    code+=method('advance',[],tick+invoke('paint'))
    unit=div(read('heightRef'),1080)
    scale=mul(unit,clamp(var('size'),60,140))
    edge=mul(.13,scale)
    half=mul(2.11,scale)
    x=clamp(add(read('center'),mul(var('dx'),unit)),half,sub(mul(2,read('center')),half))
    apply=put('_x',sub(x,var('insetX')))+put('_xscale',scale)+put('_yscale',scale)
    apply+=put('_y',sub(clamp(mul(add(16,var('dy')),unit),edge,sub(read('heightRef'),edge)),var('insetY')))
    apply+=put('numbers',var('digits'))+put('goal',math('max',0,var('percent')))
    apply+=when(var('snap'),put('value',read('goal')))
    apply+=put('_visible',True)+put('then',timer)+put('onEnterFrame',read('advance'))+invoke('advance')
    code+=method('setMilk',['percent','size','dy','digits','snap','dx','insetX','insetY'],apply)
    return code+put('initialized',True)

def movie_data(action):
    widget=sprite(4,place(1,1)+place(3,2,'milk')+tag(12,logic()+b'\x07\0')+FRAME)
    root=art()+widget+place(4,1,'widget')
    if action:
        root+=tag(12,action+b'\0')
    return movie(root+STOP)

def build(preview=None):
    return movie_data(None if preview is None else run(var('widget'),'setMilk',preview,100,0,1,1,0,0,0))

if __name__=='__main__':
    Path(sys.argv[1]).write_bytes(build())
