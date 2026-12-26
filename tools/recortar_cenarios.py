from PIL import Image, ImageFilter
import numpy as np, os
src='/home/hatch/workspace/user/media_library/image/image-b3f6f395.png'
out='/home/hatch/workspace/arcane-war-godot/assets/backgrounds'
os.makedirs(out,exist_ok=True)
im=Image.open(src).convert('RGB')
cols=[(0,834),(839,1672)]; rows=[(0,327),(333,623),(628,941)]
names=[["academia","vila"],["floresta","ruinas"],["montanhas","fortaleza"]]
for r,(y0,y1) in enumerate(rows):
  for c,(x0,x1) in enumerate(cols):
    p=im.crop((x0,y0,x1,y1))
    a=np.asarray(p).astype(int)
    # detect gold plaque border in top-left region
    gold=(a[:70,:380,0]>140)&(a[:70,:380,1]>90)&(a[:70,:380,2]<90)
    ys,xs=np.where(gold)
    lx0,lx1=6,min(p.width,xs.max()+16)
    ly0,ly1=6,52
    print(names[r][c],p.size,'label',lx0,ly0,lx1,ly1)
    # clone: mirror horizontally the strip right of label, feather edges
    w=lx1-lx0; h=ly1-ly0
    donor=p.crop((lx1,ly0,lx1+w,ly1)).transpose(Image.FLIP_LEFT_RIGHT)
    # slight darken to match left side shading
    donor=donor.point(lambda v:int(v*0.92))
    mask=Image.new('L',(w,h),255).filter(ImageFilter.GaussianBlur(3))
    p.paste(donor,(lx0,ly0),mask)
    p.save(f"{out}/{names[r][c]}.png",optimize=True)
print("done")
