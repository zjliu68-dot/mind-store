"""Rebuild the two training character atlases with Python and Pillow.
Run from the Godot project root. No source images are read.
School cast rows: A Duo, Ji, Sun, Chen, Wu, mother, classmate.
Columns: calm, happy, worried, sad, surprised, thinking, relieved, serious,
then the same eight poses blinking. Each frame is 48 by 56 pixels.
"""
from PIL import Image, ImageDraw,ImageOps
# palettes: outline, deep shade, midtone, light, highlight, shirt shadow, shirt, light
specs = [
 '402436 643037 964339 c96541 f69958 16505b 23827f 56b89a', # Aduo
 '35253b 573144 7e403f a65b48 dc835c bc582f f29a36 ffce57', # Ji
 '252039 312e48 434366 59618a 8396ac 214556 307265 64b689', # Sun
 '342137 4e2933 71382e 9d5435 d5844b 8b3741 d45046 ff9360', # Chen
 '2c203e 443059 64416c 865988 b7809d 614986 9463b1 c69bcf', # Wu
 '3c2133 512837 76394a 9d5150 c87b5d 913950 bf5962 f28a71', # Mom
 '392434 623342 944f41 bd754d e3a759 305181 4b85bb 75c1d7']
def pixel(c):return '#'+c
def r(x,y,w,h,c):
 if w>0 and h>0:d.rectangle((x,y,x+w-1,y+h-1),pixel(c))
def e(x,y,w,h,c):d.ellipse((x-w,y-h,x+w,y+h),pixel(c))
def p(a,c):d.polygon(a,pixel(c))
def l(a,c,t=1):d.line(a,pixel(c),width=t)
def star(x,y,c):
 r(x-2,y,5,1,c);r(x,y-2,1,5,c);r(x,y,1,1,white)
def flower(x,y):
 for a,b in [(-3,0),(0,-3),(3,0),(0,3)]:
  e(x+a,y+b,2,2,ink)
 for a,b in [(-2,-1),(1,-2),(2,1),(-1,2)]:e(x+a,y+b,1,1,white)
 e(x,y,1,1,'fcab43');r(x-1,y-1,1,1,'fff190')
def bow(x,y,c,hi):
 for s in [-1,1]:
  p([(x,y),(x+s*4,y-3),(x+s*6,y-3),(x+s*6,y+3),(x+s*4,y+3)],ink)
  p([(x,y),(x+s*4,y-2),(x+s*5,y-2),(x+s*5,y+2),(x+s*4,y+2)],c)
  l([(x+s*2,y-1),(x+s*4,y-2)],hi)
 r(x-1,y-1,3,3,hi)
def headbase():
 global fy
 fy=1 if m in [2,3,5] else 0
 if n==5:
  e(31,8,9,8,ink);e(31,8,8,7,deep);e(31,6,7,5,mid)
  l([(26,6),(29,3),(34,3),(36,5)],light,2)
  r(34,6,6,2,'f9ac55');e(39,6,1,1,gold)
 if n==1:
  # high tied side ponytail
  e(37,14,8,10,ink);e(37,14,7,9,deep)
  p([(34,11),(39,7),(43,10),(45,21),(43,27),(47,27),(44,31),(38,32),(33,29)],ink)
  p([(36,11),(40,8),(43,12),(44,21),(41,28),(45,28),(42,30),(35,29)],mid)
  l([(40,10),(42,14),(42,22),(40,26)],light,2)
  l([(43,15),(43,18)],shine)
  bow(36,9,'cc4c4c','ff9871')
 if n in [0,4]:
  p([(8,16),(39,17),(40,28),(43,33),(40,33),(41,37),(36,39),(10,39),(5,36),(7,34),(4,33),(7,27)],ink)
  p([(9,22),(38,18),(38,27),(41,32),(38,31),(39,36),(33,38),(13,38),(7,36),(9,32),(6,33),(9,26)],deep)
  l([(9,25),(9,31),(7,34)],light,2)
  l([(37,25),(38,32),(40,34)],mid,2)
 if n==4:
  for x in [10,36]:
   for k in range(4):
    e(x+k%2,30+k*3,3,3,ink)
    e(x+k%2,29+k*3,2,2,mid)
    r(x-1+k%2,28+k*3,2,1,light)
   bow(x,40,'528683','9be1bd')
 e(23,19,17,16,ink)
 e(23,19,16,15,deep)
 if n in [2,3,6]:
  p([(8,22),(4,20),(7,18),(3,14),(9,13),(7,8),(13,8),(12,5),(19,5),(22,1),(25,4),(33,3),(33,7),(40,9),(38,12),(43,15),(40,18),(42,23),(36,27)],ink)
  p([(9,21),(6,20),(9,18),(5,15),(11,14),(9,9),(15,10),(14,6),(20,7),(22,3),(25,6),(31,5),(31,8),(38,10),(36,13),(41,15),(38,18),(40,21),(36,25)],mid)
  if n==3:
   l([(25,6),(27,2),(30,1),(31,3)],ink,2)
 if n in [0,1]:
  l([(20,5),(17,2),(14,2),(12,4)],ink)
  l([(20,5),(23,2),(25,2)],ink)
 e(23,17,15,13,mid)
 e(22,13,13,8,light)
 # ears
 for x in (10,36):
  e(x,24,3,4,ink);e(x,24,2,3,shadow);r(x-1,23,2,2,blush)
  if n in [0,5]:e(x,28,1,1,gold);r(x,27,1,1,white)
def body():
 # legs
 adult=n in [0,5]
 for x in [17,25]:
  r(x,43,7,11,ink);r(x+1,44,5,7,'4c4260' if adult else '6a6680')
  r(x+1,49,5,2,white);r(x-1,51,8,4,ink);r(x,51,6,2,coat);r(x-1,53,7,1,white)
 p([(14,35),(18,32),(28,32),(32,35),(34,46),(31,48),(14,48),(12,46)],ink)
 r(15,36,16,11,coat);r(16,34,14,12,shirt);r(16,35,5,10,hi)
 r(21,34,4,12,hi)
 if n in [0,4,5]:
  p([(17,37),(29,37),(32,48),(14,48)],coat)
  p([(19,36),(27,36),(30,47),(16,47)],shirt)
  r(17,46,12,1,hi);r(20,41,7,4,coat);r(21,42,5,2,hi)
  if n==0:star(23,42,gold)
  if n==4:r(25,41,2,2,'79ddbc');r(22,43,1,1,'ff9c79')
 if n==1:
  r(14,44,18,4,ink);r(15,44,16,3,'484065')
  for x in [17,21,25,29]:r(x,45,1,2,'706183')
 if n in [2,3,6]:
  r(22,34,2,12,coat);r(23,35,1,11,white)
  r(15,45,16,1,hi);r(26,39,3,2,white);r(27,39,1,1,gold)
  if n==3:
   l([(15,35),(19,38),(21,38)],white,2);l([(26,38),(31,35)],white,2)
 else:
  p([(15,33),(20,38),(23,35),(26,38),(31,33)],white)
  if n in [0,1,4]:bow(23,36,'ce5150' if n!=1 else '5089a0','ffa467' if n!=1 else 'a2e0de')
  else:r(22,36,2,2,gold)
 # sleeves
 for s in [-1,1]:
  def arm(a,c,w):l([(23+s*x,y) for x,y in a],c,w)
  pts=[(8,36),(10,40),(10,43)]
  if m in (2,5,7) and s==-1:pts=[(8,36),(10,40),(6,40),(4,37)]
  if m==3:pts=[(8,36),(10,41),(6,44),(2,43)]
  if m==4:pts=[(8,36),(11,39),(12,35)]
  if m==1 and s==1:pts=[(8,37),(12,40),(15,34)]
  if m==6:pts=[(8,36),(9,40),(5,41),(2,39)]
  for c,w in [(ink,7),(coat,5),(hi if n not in [0,4] else white,3)]:arm(pts,c,w)
  for a,b in pts[1:-1]:e(23+s*a,b,2,2,hi if n not in [0,4] else white)
  x,y=pts[-1];x=23+s*x
  e(x,y,3,3,ink);e(x,y,2,2,shadow);e(x,y-1,2,1,skin)
  if n==4 and s==1 and m in (0,2,3,5,7):
   l([(x-3,y+4),(x+2,y-7)],ink,2);l([(x-3,y+3),(x+1,y-6)],gold)
def face():
 # jawline and layered fringe shadow
 a=[(10,15),(15,10),(31,10),(36,15),(35,26),(32,30),(26,33),(19,33),(13,30),(10,26)]
 p(a,ink)
 p([(11,15),(16,11),(31,11),(35,15),(34,26),(31,29),(26,32),(19,32),(13,29),(11,26)],shadow)
 p([(12,18),(18,14),(30,14),(34,18),(33,26),(30,29),(26,31),(18,31),(13,28),(12,25)],skin)
 r(18,29,8,2,skin)
 # two tiny cheek marks
 for x in [14,30]:
  e(x,26,2,1,blush);r(x-1,26,1,1,'ffb79d');r(x+1,26,1,1,'ffb79d')
 for s in [-1,1]:
  x=22+s*6
  def eye(a,c,w=1):l([(x+s*i,y+fy) for i,y in a],c,w)
  if m in [2,3,5]:
   eye([(-3,17),(-2,18),(1,19),(3,19)],deep)
  elif m==7:
   eye([(-3,19),(-2,19),(2,17),(3,17)],deep,2)
  elif m==4:
   eye([(-2,17),(0,16),(2,16)],deep)
  else:
   eye([(-2,18),(0,17),(3,18)],deep)
  y=20+fy
  if m in [1,6] or blink:
   if blink or m==6:eye([(-2,22),(-1,23),(1,23),(3,22)],ink,2)
   else:eye([(-2,23),(-1,21),(1,21),(3,23)],ink,2)
  else:
   h=6 if m==4 else 4 if m==3 else 5
   r(x-2,y,5,h,white)
   r(x-2,y,4,h,ink)
   r(x-1,y+2,2,h-2,iris);r(x,y+1,1,h-2,ink)
   r(x-1,y+h-1,2,1,shine)
   r(x-2,y+1,1,1,white)
   r(x-2,y,5,1,ink)
   if n in [0,1,4,5]:
    eye([(1,20),(2,20),(3,19)],ink)
    eye([(-1,20),(1,20)],ink,2)
   if m==3:r(x-2,y+h,4,1,'8ccbd5');r(x-2,y+h,1,1,white);r(x+s*2,y+h+1,1,1,'8ccbd5')
 if m==0:l([(20,27),(21,28),(23,28),(24,27)],'963f44')
 if m==1:
  p([(19,26),(25,26),(24,29),(22,30),(20,29)],'842e41');r(21,28,3,2,'ff8880');r(20,26,5,1,white)
 if m==2:
  l([(20,29),(21,28),(22,29),(23,28),(24,29)],'8c4246')
 if m==3:l([(20,29),(21,28),(23,28),(24,29)],'8b4147')
 if m==4:e(22,28,1,2,'8e3541');r(22,29,1,1,'f8918a')
 if m==5:r(21,28,3,1,'994244')
 if m==6:l([(20,27),(21,28),(23,28),(25,26)],'8c3742')
 if m==7:r(20,28,5,1,'863948')
def fringe():
 def lock(a):
  p([(x,y+1) for x,y in a],deep);p(a,mid)
 if n in [0,5]:
  lock([(8,18),(11,10),(24,9),(26,12),(22,16),(18,18),(21,14),(16,17),(13,18),(11,23),(11,27),(8,23)])
  lock([(23,10),(34,9),(39,17),(38,24),(36,26),(35,23),(32,18),(29,17),(26,13),(28,16),(25,14)])
  l([(12,16),(16,12),(21,11),(18,14)],light,2)
  l([(29,12),(32,14),(35,18)],light)
  if n==0:
   l([(10,18),(9,24),(12,29),(11,33),(9,34)],mid,2)
   l([(34,17),(35,23),(33,28),(34,32),(36,31)],light,2)
   flower(35,14)
  else:
   l([(21,8),(27,8),(33,12),(35,16)],light,2)
   r(12,13,5,1,gold);r(12,15,4,1,gold)
 elif n==1:
  lock([(7,15),(12,10),(34,10),(38,15),(36,25),(33,21),(32,16),(29,15),(31,17),(27,16),(24,12),(25,16),(22,15),(21,13),(17,16),(13,16),(10,22),(10,26),(8,23)])
  l([(14,12),(12,15),(11,20)],light,2);l([(24,10),(28,14)],light)
  r(10,14,5,2,'ffcf55');r(11,17,3,1,'ffef9b')
  star(34,15,gold)
 elif n==4:
  lock([(8,14),(13,9),(34,9),(37,19),(35,26),(32,16),(27,16),(26,13),(25,16),(18,16),(19,13),(17,16),(13,16),(10,25),(8,22)])
  l([(14,11),(13,14)],light,2)
  l([(31,11),(31,14)],light,2)
  # beret
  p([(6,13),(6,9),(11,4),(21,2),(32,3),(39,6),(41,10),(39,15),(31,12),(20,11),(10,14)],ink)
  p([(7,12),(8,8),(12,5),(22,3),(32,4),(39,7),(40,10),(38,13),(27,10),(17,10)],'307176')
  p([(9,9),(15,5),(24,4),(33,5),(29,6),(20,6),(16,8)],'50af9e')
  r(23,1,4,2,ink);r(24,0,3,2,shirt)
  star(34,9,'ffde68')
 else:
  lock([(7,18),(11,11),(18,10),(19,13),(15,16),(13,15),(11,21),(10,23)])
  if n==2:
   lock([(12,11),(29,8),(35,10),(38,16),(37,22),(34,20),(31,15),(29,16),(26,13),(21,16),(22,13),(16,16)])
   l([(23,10),(19,14)],light,2)
   l([(32,11),(35,14)],light,2)
  else:
   lock([(14,10),(26,9),(35,11),(38,20),(36,23),(33,16),(30,17),(28,12),(27,16),(25,14),(20,17),(21,13),(18,16),(14,15)])
   l([(32,11),(36,14)],light,2)
  if n==6:
   p([(6,13),(8,8),(12,4),(23,2),(32,3),(38,8),(39,13),(30,12),(15,13),(8,16)],ink)
   p([(8,12),(10,7),(16,4),(27,3),(34,6),(37,11),(23,10)],shirt)
   r(8,11,28,2,coat);r(4,13,16,2,ink);r(5,13,12,1,hi);star(21,7,white)
 if n not in (4,6):
  l([(11,11),(14,8),(18,7),(22,7)],light,2)
  r(12,10,3,1,shine);r(15,9,4,1,shine);r(20,9,1,1,shine)
  r(29,9,2,1,shine);r(31,10,2,1,light)
 if m==2:
  p([(38,14),(41,19),(41,21),(38,23),(35,21),(35,19)],'2a6484')
  p([(38,16),(40,20),(39,21),(37,21),(36,20)],'7de1ed')
  r(37,19,1,2,white)
 if m==4:
  r(41,4,3,7,ink);r(42,4,1,6,gold);e(42,13,1,1,gold)
white='fff6dd';gold='ffd65c'
atlas=Image.new('RGBA',(48*16,56*len(specs)))
for n,spec in enumerate(specs):
 ink,deep,mid,light,shine,coat,shirt,hi=spec.split()
 skin,shadow,blush=('ffdfba','f4a280','fc9481') if n not in (2,3) else ('ffd5ab','e99c75','f79378')
 iris=mid if n not in [0,4] else ('317572' if n==0 else '775291')
 for m in range(8):
  for blink in [0,1]:
   im=Image.new("RGBA",(48,56))
   d=ImageDraw.Draw(im)
   headbase();body();face();fringe()
   atlas.paste(im,(48*(m+8*blink),56*n))
atlas.save("assets/characters/school_cast.png")
# row layout: 0-4 outfits, 5-34 hair (style x dye), 35-36 faces, 37-44 extras, 45-50 packs
# Two banks of three directions each, one per look.
layers=Image.new('RGBA',(48*6,56*51))
def layer(row):
 global im,d
 im=Image.new("RGBA",(48,56))
 d=ImageDraw.Draw(im)
def put(row):
 layers.paste(im,(48*(direction+3*look),56*row))
def pack(k):
 if k==0:return
 c=['','5ba4d1','ffc244','67b37b','e26973','ffae46'][k]
 if side:
  frame(6,32,12,15,[ink,coat,c])
  r(7,36,7,2,white);r(9,38,2,2,gold)
  return
 if not back:
  for x in [14,29]:
   r(x,35,3,8,ink);r(x,34,2,7,c);r(x,40,2,1,gold)
  return
 frame(13,31,21,17,[ink,deep,c])
 r(15,33,17,4,c)
 frame(16,39,15,7,[ink,c]);r(18,39,11,1,white);r(26,40,2,2,gold)
 if k==4:
  frame(15,35,17,10,[ink,white]);l([(16,36),(23,41),(30,36)],'c47453')
  p([(20,39),(21,38),(23,39),(25,38),(26,39),(23,42)],'ec5c5d')
 if k==5:
  for x in [16,30]:e(x,32,3,3,ink);e(x,32,2,2,gold)
  e(23,40,8,6,white)
  for x in [19,27]:r(x,38,2,3,ink)
  r(22,41,3,1,'b44a4e')
def frame(x,y,w,h,cs):
 for i,c in enumerate(cs):r(x+i,y+i,w-2*i,h-2*i,c)
def extra(k):
 x=17 if side else 35
 if k==1 and not back:
  if side:r(21,21,10,2,ink)
  else:r(19,21,7,1,ink)
  for a in ([32] if side else [16,28]):
   l([(a-4,19),(a+4,19),(a+4,24),(a+2,26),(a-2,26),(a-4,24),(a-4,19)],ink)
   r(a-3,20,1,2,'a6efff')
 if k==2:bow(x,13,'db484a','ffad80')
 if k==3:
  e(23,11,16,9,ink);e(23,11,15,8,'327384')
  r(8,10,31,6,'327384');r(8,15,32,2,ink)
  r(9,15,29,1,'62b4ba')
  if side:r(30,15,15,2,ink);r(29,14,14,2,'62b4ba')
  if not back:star(34 if side else 23,9,white)
  r(21,1,5,2,ink)
 if k==4:
  bow(x,14,'e8739c','ffd0d2');e(x,14,3,3,'f594ab');r(x-1,12,1,4,white)
 if k==5 and not back:
  a=29 if not side else 24
  frame(a-3,38,7,6,[ink,gold]);p([(a-4,39),(a,35),(a+4,39)],'e85c44');r(a,41,2,3,deep)
 if k==6:
  e(23,10,17,8,ink);e(23,10,16,7,'bc4558')
  r(8,12,31,5,'a33951')
  for i,c in enumerate(['f34f56','ffb754','ffda6a','7dde87','85abff']):r(11+i*5,12,5,3,c)
  r(22,0,4,3,ink)
 if k==7:
  frame(13,31,21,6,[deep,'68c99c','9ce6bb'])
  frame(16,35,6,10,[deep,'74d9ac']);r(17,42,4,1,white)
def student_hair(k):
 global n
 n=[2,3,5,1,5,0][k]
 if k==4:
  for x in ([9,37] if not side else [9]):
   e(x,21,7,11,ink);e(x,21,6,10,deep);e(x,22,5,8,mid);e(x-2,19,2,4,light)
   bow(x,14,'e96755','ffa173')
 if k==5:
  for x in ([7] if side else [7,31]):
   frame(x,17,7,24,[ink,deep,mid])
   r(x+2,28,1,9,light)
  if back:r(11,21,24,15,deep)
 if k==2:
  frame(7,16,32,14,[ink,deep,mid]);r(8,27,30,2,deep)
 if k==3:
  x=9 if side else 34
  e(x,17,8,14,ink);e(x,16,7,12,deep);e(x,16,6,11,mid);e(x-2,13,3,7,light);bow(x,9,'c55048','fa9872')
 e(23,18,17,15,ink);e(23,18,16,14,deep);e(22,16,15,12,mid);e(21,13,13,8,light)
 if k==1:
  p([(8,18),(4,13),(10,13),(8,7),(14,8),(14,3),(20,5),(24,0),(26,5),(32,4),(33,8),(41,11),(38,13),(43,16),(36,20)],ink)
  p([(10,19),(6,14),(12,14),(10,8),(16,10),(16,5),(21,8),(24,3),(26,7),(30,6),(32,9),(38,11),(37,14),(40,16),(34,20)],mid)
 if back:
  e(23,20,14,11,mid)
  if k==3:
   e(23,22,8,12,deep);e(23,22,6,11,mid);bow(23,15,'cc4441',gold)
  for x in [14,20,29]:r(x,22,1,5,light)
 elif side:
  p([(24,16),(36,15),(38,21),(40,24),(38,25),(38,29),(33,33),(22,33),(17,28)],ink)
  p([(24,16),(35,15),(37,20),(39,24),(37,25),(37,29),(33,32),(22,32),(18,28)],skin)
  p([(18,14),(30,12),(39,16),(39,19),(35,17),(33,19),(32,15),(28,20),(26,19),(24,26),(19,25)],mid)
  r(35,19,3,2,skin);r(37,24,2,3,skin)
  e(20,24,3,3,shadow);e(20,23,2,2,skin)
  if k in (2,5):r(13,22,6,9,deep)
 else:
  for x in [10,36]:
   e(x,24,3,4,ink);e(x,24,2,3,shadow)
  p([(10,15),(36,15),(35,26),(32,30),(26,33),(19,33),(13,30),(10,26)],ink)
  p([(11,15),(35,15),(34,26),(31,29),(26,32),(19,32),(13,29),(11,26)],shadow)
  p([(12,16),(34,16),(33,26),(30,29),(26,31),(18,31),(13,28),(12,25)],skin)
  if k in (0,1,3):fringe()
  if k==3:
   e(30,7,6,5,ink);e(30,7,5,4,mid);r(29,4,4,1,light)
   bow(30,8,'b34649','f7975d')
  elif k not in (0,1):
   p([(8,11),(36,10),(37,26),(34,26),(32,16),(28,16),(26,13),(26,16),(19,16),(18,13),(16,16),(13,16),(11,26),(8,26)],mid)
   r(32,14,2,6,light)
   if k==5:r(10,18,2,17,mid);r(34,18,2,17,mid)
 r(13,10,3,1,shine);r(15,9,4,1,shine);r(20,9,1,1,shine);r(29,10,2,1,shine)
def boy_hair(k):
 # Six short cuts. The sides of the crown stay visible in profile and from behind.
 if k==1:
  student_hair(1)
  return
 student_hair(0)
 if k==0:return
 if k==2:
  e(23,11,16,8,ink);e(23,11,15,7,deep);e(23,11,14,6,mid)
  e(21,10,12,5,light)
  if not back:
   r(13 if not side else 25,17,20 if not side else 11,2,skin)
   r(9,12,29,5,mid);r(10,16,27,1,deep)
   for x in [14,21,29,34]:r(x,15,1,2,deep)
   if side:r(22,17,3,6,mid)
  else:e(23,18,15,9,mid)
 elif k==3:
  p([(6,16),(10,7),(16,4),(26,1),(34,2),(32,5),(38,8),(40,16),(33,14),(29,11),(17,16)],ink)
  p([(8,15),(11,8),(17,5),(26,2),(32,3),(30,5),(37,9),(38,15),(32,13),(29,10),(17,15)],mid)
  l([(12,12),(18,8),(26,6),(30,6)],light,3)
  l([(17,15),(24,12),(30,8),(34,13)],deep,1)
 elif k==4:
  p([(7,14),(8,6),(14,8),(13,2),(20,4),(23,0),(28,4),(34,2),(33,6),(39,5),(38,15)],ink)
  p([(8,14),(9,8),(16,10),(15,4),(20,6),(23,2),(28,6),(32,4),(31,9),(37,7),(37,14)],mid)
  for x in (12,17,22,27,32):l([(x,11),(x+1,8),(x,7)],light,2)
  if not back:
   p([(14,12),(32,12),(32,15),(29,16),(28,14),(24,16),(21,13),(17,16),(14,15)],mid)
   if not side:r(17,16,11,2,skin)
 else:
  curls=[(10,12,5),(15,8,6),(22,6,6),(30,8,6),(36,12,5)]
  for x,y,a in curls:e(x,y,a,a,ink)
  for x,y,a in curls:
   e(x,y,a-1,a-1,mid)
   l([(x-3,y),(x-2,y-2),(x+1,y-2)],light,2)
  for x in [13,20,27,33]:
   e(x,13,4,3,deep);e(x,12,4,3,mid)
  if back:
   for x in [12,18,25,32]:e(x,24,5,5,deep);e(x,23,5,5,mid)
 r(13,10,3,1,shine);r(15,9,3,1,shine);r(28,8,2,1,shine)

def boy_outfit(k):
 # Straight shorts, striped socks and sneakers. Keep the walking split at y=48.
 for x in [17,25]:
  r(x,44,7,7,ink);r(x+1,45,5,4,'384563');r(x+1,47,4,1,'5c7192')
  r(x+1,49,5,2,white);r(x-1,51,8,4,ink);r(x,51,6,2,coat)
  r(x,51,3,1,hi);r(x-1,53,7,1,white)
 r(15,44,17,3,ink);r(16,45,15,1,coat)
 if k==0:
  if not back:
   r(17,33,13,12,shirt)
   p([(17,33),(29,33),(23,40)],white)
   p([(21,34),(25,34),(23,36),(25,40),(23,42),(21,40),(22,36)],'bf4240')
   r(26,40,3,3,white);r(27,40,1,2,gold)
  r(16,44,15,1,white)
 if k==4:
  r(17,43,13,3,shirt);r(17,45,13,1,hi)

def boy_extra(k):
 if k==2:
  # Over-ear headphones with padded ear cups.
  if not side:
   l([(6,23),(6,14),(9,9),(14,5),(20,3),(27,3),(33,5),(38,10),(40,15),(40,23)],ink,3)
   l([(6,18),(6,14),(9,9),(14,5),(20,3),(27,3),(33,5),(38,10),(40,15),(40,19)],'49b6bf')
  else:
   l([(15,5),(17,9),(19,21)],ink,4)
   l([(15,5),(17,9),(19,21)],'49b6bf',2)
  for x in ([19] if side else [7,39]):
   e(x,23,4,6,ink);e(x,22,3,5,'315278');e(x,22,2,3,'54c5c2');r(x-1,21,2,2,white)
 elif k==4:
  x=15 if side else 34
  p([(x,9),(x+5,9),(x+2,13),(x+5,13),(x-3,20),(x-1,15),(x-4,15)],ink)
  p([(x,10),(x+3,10),(x,14),(x+2,14),(x-1,17),(x,14),(x-2,14)],gold)
 else:extra(k)

def features(k):
 if back:return
 if k==1:
  for x in ([32] if side else [16,28]):
   r(x-2,18,5,1,deep);r(x-1,17,3,1,deep)
   r(x-2,20,5,4,white);r(x-2,20,4,4,ink)
   r(x-1,22,2,2,'425276');r(x-2,21,1,1,white);r(x-1,23,2,1,'65a6b6')
   r(x-3 if x==16 else x,25,3,1,'f5a07d')
  x=34 if side else 20
  r(x,27,4 if side else 6,2,'843846');r(x+1,28,2 if side else 4,1,'ed795b')
  if not side:r(21,27,4,1,white);r(22,29,2,1,'a94140')
  return
 if not side:
  for x in [14,30]:e(x,26,2,1,blush)
  l([(20,27),(21,28),(23,28),(24,27)],'963f44')
 else:
  e(29,26,2,1,blush)
  r(34,28,3,1,'963f44')
 for x in ([32] if side else [16,28]):
  r(x-2,18,5,1,ink)
  r(x-2,20,5,5,white);r(x-2,20,4,5,ink)
  r(x-1,23,2,2,'95504a')
  r(x-2,21,1,1,white);r(x-1,24,2,1,'e48c55')
  r(x-3 if x<20 else x+1,20,3,1,ink)
  r(x-3 if x<20 else x+2,19,1,1,ink)
  r(x-1,26,2,1,'ff957b')

for column in range(6):
 look,direction=divmod(column,3)
 back=direction==1;side=direction==2
 skin,shadow,blush='ffdfba','f4a280','fc9481';ink='372337';deep='48304a'
 for k in range(5):
  layer(k)
  coat,shirt,hi=['305177 4e92b2 fff7de','af4541 f48246 ffbd64','3c4774 5580b7 ffd66a','24506a 46a299 92e7bd','1b5059 288a79 ffe8ad'][k].split()
  n=([2,3,6,2,0] if look else [1,3,6,2,0])[k];m=0
  body()
  if not back:
   if k==1:
    r(20,34,2,5,white);r(24,34,2,5,white);r(18,41,10,3,hi)
   if k==2:
    r(17,34,12,6,hi);r(19,34,2,8,coat);r(25,34,2,8,coat)
    r(19,39,8,5,shirt);r(20,40,1,1,gold);r(25,40,1,1,gold)
   if k==0:
    r(17,39,12,5,shirt);r(17,39,1,5,hi)
  else:r(15,34,16,11,shirt)
  if look:boy_outfit(k)
  put(k)
 for k in range(6):
  for z,colors in enumerate(['231f35 30263e 423854 564e69 817795','382438 512f39 764139 a65c43 dd895a','522e36 83473a b86f43 dc9656 ffd48b','452037 6e2e3a 9f4340 c8654e fca068','22213f 2c3356 424e81 5c70a5 8dace0']):
   ink,deep,mid,light,shine=colors.split()
   j=5+k*5+z;layer(j)
   if look:boy_hair(k)
   else:student_hair(k)
   put(j)
 ink='362232';deep='553549';coat='6b4443'
 for start,count,fn in [(35,2,features),(37,8,boy_extra if look else extra),(45,6,pack)]:
  for k in range(count):
   layer(start+k);fn(k);put(start+k)
layers.save('assets/characters/student_layers.png')
