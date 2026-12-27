"""Minimal uncompressed SWF8 / AVM1 writer for this HUD. All coordinates in pixels."""
from struct import pack
def u(n): return pack('<H',n)
def string(s): return s.encode()+b'\0'
def tag(k,b=b''):
    return (u(k*64+len(b)) if len(b)<63 else u(k*64+63)+pack('<I',len(b)))+b
def bits(n,w): return format(n&((1<<w)-1),f'0{w}b')
def block(b):
    b+='0'*(-len(b)%8)
    return int(b,2).to_bytes(len(b)//8,'big')
def signed(coords):
    n=max(abs(x).bit_length() for x in coords)+1
    return bits(n,5)+''.join(bits(x,n) for x in coords)
def rect(*xy): return block(signed([round(20*x) for x in xy]))
def twip(pt): return tuple(round(x*20) for x in pt)
def place(id,depth,name='',x=0,y=0):
    matrix=block('00'+signed(twip((x,y))))
    return tag(26,bytes([38 if name else 6])+u(depth)+u(id)+matrix+(string(name) if name else b''))
FRAME=tag(1)
STOP=tag(12,b'\x07\0')
END=tag(0)
def sprite(id,content,n=1): return tag(39,u(id)+u(n)+content+END)
def shape(id,polygons):
    colors=list(dict.fromkeys(c for c,p in polygons))
    assert len(colors)<255
    n=len(colors).bit_length()
    styles=bytes([len(colors)])+b''.join(b'\0'+c.to_bytes(3,'big')+b'\xff' for c in colors)+bytes([0,n<<4])
    stream=''
    coords=[]
    for color,pts in polygons:
        coords.extend(pts)
        x,y=twip(pts[0])
        stream+='000101'+signed((x,y))+bits(colors.index(color)+1,n)
        for pt in pts[1:]+pts[:1]:
            a,b=twip(pt)
            dx,dy=a-x,b-y
            width=max(abs(dx).bit_length(),abs(dy).bit_length(),1)+1
            stream+='11'+bits(width-2,4)+'1'+bits(dx,width)+bits(dy,width)
            x,y=a,b
    xs,ys=zip(*coords)
    return tag(32,u(id)+rect(min(xs),max(xs),min(ys),max(ys))+styles+block(stream+'000000'))

def op(k,b): return bytes([k])+u(len(b))+b
def val(x):
    if isinstance(x,bytes): return x
    if isinstance(x,str): return op(150,b'\0'+string(x))
    if isinstance(x,bool): return op(150,bytes([5,x]))
    if x is None: return op(150,b'\x02')
    return op(150,b'\x01'+pack('<f',x))
def var(name): return val(name)+b'\x1c'
def get(obj,key): return obj+val(key)+b'\x4e'
def setprop(obj,key,x): return obj+val(key)+val(x)+b'\x4f'
def call(obj,name,*args):
    return b''.join(val(a) for a in reversed(args))+val(len(args))+obj+val(name)+b'\x52'
def run(*args): return call(*args)+b'\x17'
def when(expr,actions):
    return expr+b'\x12'+op(157,u(len(actions)))+actions
def function(params,body):
    body+=b'\0'
    return op(155,b'\0'+u(len(params))+b''.join(string(p) for p in params)+u(len(body)))+body
def binary(k):
    return lambda a,b:val(a)+val(b)+bytes([k])
add,sub,mul,div,lt,eq,mod=map(binary,[71,11,12,13,72,73,63])
def math(name,*args): return call(var('Math'),name,*args)
def movie(data):
    body=rect(0,1280,0,720)+u(60*256)+u(1)+tag(69,bytes(4))+data+FRAME+END
    return b'FWS\x08'+pack('<I',len(body)+8)+body
