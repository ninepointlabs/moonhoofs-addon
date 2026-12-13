import sys,re,subprocess
from bs4 import BeautifulSoup
UA='Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
for path in sys.argv[1:]:
    url='https://db.icy-veins.com/wow-forever/'+path
    h=subprocess.run(['curl','-sL','-A',UA,'--max-time','30',url],capture_output=True).stdout.decode('utf-8','replace')
    open('raw/ivdb_'+path.replace('/','_')+'.html','w').write(h)
    s=BeautifulSoup(h,'html.parser'); [t.decompose() for t in s(['script','style','nav','footer','header'])]
    title=s.title.get_text(strip=True) if s.title else ''
    t=re.sub(r'\n\s*\n+','\n',s.get_text('\n'))
    i=t.find('Report it to us'); t=t[i:] if i>=0 else t
    j=t.find('Spotted something wrong'); t=t[:j] if j>=0 else t
    print('=====',url,'|',title); print(re.sub(r'\s+',' ',t)[:700])
