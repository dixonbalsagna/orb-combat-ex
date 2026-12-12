# unswap.py <stage.gd clean> <out> <n>: line n of _swap (0 first) keeps its read and loses its two writes, so that field isn't swapped. Prints the field, or nothing past the end
import sys,re
s=open(sys.argv[1],newline='').read(); n=int(sys.argv[3])
i=s.index('static func _swap('); i=s.index('\n',i)+1; j=s.index('\n\n',i)
L=s[i:j].split('\n')
if n>=len(L): sys.exit(0)
m=re.match(r'^(\t(?:var )?\w+(?::? ?\w*)? ?=? ?.*?); S\.(\w+) = r\.\2; r\.\2 = \w+$',L[n]); assert m,L[n]
L[n]=m.group(1)
open(sys.argv[2],'w',newline='').write(s[:i]+'\n'.join(L)+s[j:]); print(m.group(2))
