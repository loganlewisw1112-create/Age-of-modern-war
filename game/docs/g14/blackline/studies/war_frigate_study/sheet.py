# py -3.13 -I sheet.py <story_shot> <cols> <width>  -> out/t_<story_shot>.png, all rendered frames of a shot side by side
import sys,glob; from PIL import Image,ImageDraw
n,c,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); F=sorted(glob.glob(f'out/film/{n}/*.png')); I=[Image.open(f) for f in F]; h=w*I[0].height//I[0].width; s=Image.new('RGB',(w*c,h*((len(I)+c-1)//c)))
for i,m in enumerate(I): m=m.resize((w,h),Image.LANCZOS); ImageDraw.Draw(m).text((6,4),F[i][-8:-4],fill='yellow'); s.paste(m,(i%c*w,i//c*h))
s.save(f'out/t_{n}.png'); print(s.size)
