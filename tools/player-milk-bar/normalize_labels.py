"""Correct only known UI literals in the PEX string table on ANSI compiler hosts."""
from pathlib import Path
import sys, json, struct

def normalize(path):
    data=path.read_bytes()
    assert data[:4]==bytes.fromhex('fa57c0de')
    def size(i): return struct.unpack_from('>H',data,i)[0]
    pos=16
    for _ in range(3): # source file, user and machine
        pos+=2+size(pos)
    count=size(pos)
    pos+=2
    out=bytearray(data[:pos])
    labels=json.loads(Path(__file__).with_name('labels.json').read_text(encoding='utf-8'))
    remaining={text.encode() for group in labels.values() for text in group}
    replacements={}
    for expected in remaining:
        garbled=''.join(bytes([n]).decode('cp1252','replace').replace(chr(65533),chr(n)) for n in expected)
        replacements[garbled.encode()]=expected
    for _ in range(count):
        end=pos+2+size(pos)
        raw=data[pos+2:end]
        value=replacements.get(raw,raw)
        remaining.discard(value)
        out.extend(struct.pack('>H',len(value))+value)
        pos=end
    if remaining:
        raise ValueError(f'{len(remaining)} labels not recovered. Check the compiler code page.')
    out.extend(data[pos:])
    if out!=data:
        path.write_bytes(out)

if __name__=='__main__':
    normalize(Path(sys.argv[1]))
