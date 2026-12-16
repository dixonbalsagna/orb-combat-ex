import glob, re, collections
tot=collections.Counter(); per={}
others=[]
for f in sorted(glob.glob('logs/spent_*_*.log')):
    if f.endswith('spent_room_b.log') and False: pass
    lines=open(f,encoding='utf-8',errors='replace').read().split('\n')
    c=collections.Counter(); i=0
    while i<len(lines):
        if lines[i].startswith('RING '):
            block=[]; i+=1
            while i<len(lines) and lines[i].startswith('   '):
                block.append(lines[i].strip()); i+=1
            spent=lines[i] if i<len(lines) else ''
            b='\n'.join(block)
            if 'ANSWERS THE CHALLENGE' in b: k='answering his challenge (both rush and meet)'
            elif 'press_ack queued' in b: k='a queued press, still held'
            elif ': HELD' in b: k='waited as a hold, then the exchange'
            else: k='other'; others.append((f,b,spent))
            c[k]+=1
        else: i+=1
    per[f]=c; tot+=c
    chg=sum(int(re.search(r'"spent":(\d+)',l).group(1)) for l in lines if l.startswith('CHG '))
    tries=sum(int(re.search(r'"tries":(\d+)',l).group(1)) for l in lines if l.startswith('CHG '))
    n=sum(1 for l in lines if l.startswith('CHG '))
    print(f[5:-4], 'matches',n,'spent',chg,'of',tries, dict(c), 'errors', sum(1 for l in lines if 'SCRIPT ERROR' in l))
print(dict(tot))
for f,b,s in others[:6]: print('---',f,'\n',b,'\n',s)
print(len(others))
