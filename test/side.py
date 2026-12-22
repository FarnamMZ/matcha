import sys
from PIL import Image
out,names,dirs=sys.argv[1],sys.argv[2].split(','),sys.argv[3].split(',')
c=Image.new('RGB',(960*len(dirs),540*len(names)))
for i,n in enumerate(names):
    for j,d in enumerate(dirs): c.paste(Image.open(d+'/'+n+'.png').convert('RGB').resize((960,540)),(j*960,i*540))
c.save(out)
