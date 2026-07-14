import sys,re
s=open(sys.argv[1]).read()
out=[];i=0;instr=None
while i<len(s):
    c=s[i]
    if instr:
        out.append(c)
        if c=='\\': out.append(s[i+1] if i+1<len(s) else ''); i+=2; continue
        if c==instr: instr=None
        i+=1; continue
    if c in '"\'': instr=c; out.append(c); i+=1; continue
    if s.startswith('--',i):
        j=s.find('\n',i); j=len(s) if j<0 else j
        out.append(s[i:j]); i=j; continue
    if c=='`':
        j=s.find('`',i+1)
        out.append('12345'); i=j+1; continue
    out.append(c); i+=1
open(sys.argv[2],'w').write(''.join(out))
