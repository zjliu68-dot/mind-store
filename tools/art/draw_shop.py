"""Draw the stationery shop used for the first school day. Run from the project root."""
from PIL import Image,ImageDraw
import random
random.seed(174)
R=random.randint
pick=random.choice
im=Image.new('RGB',(320,200))
d=ImageDraw.Draw(im)
def b(x,y,w,h,c):
 if w>0 and h>0:d.rectangle((x,y,x+w-1,y+h-1),'#'+c)
def e(x,y,w,h,c):d.ellipse((x-w,y-h,x+w,y+h),'#'+c)
def p(a,c):d.polygon(a,'#'+c)
def l(a,c,w=1):d.line(a,'#'+c,w)
def frame(x,y,w,h,cs):
 for i,c in enumerate(cs):b(x+i,y+i,w-i*2,h-i*2,c)
def star(x,y,c):
 b(x-2,y,5,1,c);b(x,y-2,1,5,c)
ink='5a3940';dk='764340';wood='b66646';soft='da8954';light='ffbf70';gold='ffdf8c';cream='fff6d9';deep='386265';leaf='72ab66'

cream='fff6d9';teal='34716c'
b(0,0,320,200,'f6daac')
for x in range(0,320,7):b(x,0,3,70,'ffdfaf')
for y in range(62,201,18):
 for x in range(-9,320,18):
  b(x,y,18,18,'d8ac85')
  b(x+1,y+1,17,17,pick(['f9daaa','f7d8ad','f7d8ad','f5d3a7','f6d4ac']))
  b(x+1,y+1,17,1,'ffe7bf');b(x+1,y+1,1,16,'ffe7bf')
  b(x,y,2,2,'d79770')
for x in [0,310]:
 for y in range(0,200,27):
  frame(x,y,10,27,[dk,soft,wood]);b(x+2,y+2,2,21,'da8851')
for x in [0,318]:b(x,0,2,200,ink)
b(8,57,303,7,dk);b(8,57,303,3,light)
def shelf(x,y,w,h):
 b(x+3,y+3,w,h,'b8805d')
 frame(x,y,w,h,[ink,soft,light,wood,dk])
 frame(x-2,y-1,w+4,6,[dk,soft,light])
 frame(x-2,y+h-3,w+4,6,[dk,wood,soft])
def bottle(x,y,c):
 b(x+1,y-10,3,4,cream);b(x+1,y-11,3,2,dk)
 b(x,y-8,5,8,c);b(x+1,y-7,1,6,cream);b(x,y-5,5,3,'ffedb1')
def box(x,y,c):
 b(x,y-9,7,9,c);b(x+1,y-8,5,2,cream);b(x,y-1,7,1,wood);b(x+1,y-4,2,2,gold)
colors=['ef7150','a6cd83','f9c05c','82c7c8','e9938d']
for x in [18,210]:
 shelf(x,22,48,39)
 for a in range(6):
  box(x+4+a*7,40,pick(colors));bottle(x+4+a*7,57,pick(colors))
 frame(x+2,40,44,4,[wood,light])
 for a in [11,30]:
  b(x+a,41,6,3,cream);b(x+a+1,42,3,1,dk)
for x in [78,186]:
 b(x,0,2,22,dk);e(x+1,24,5,5,gold);e(x+1,24,3,3,cream)
 p([(x-7,24),(x-4,19),(x+5,19),(x+9,24)],teal);b(x-7,24,17,2,deep);b(x-3,20,3,2,'72b8a4')
# The clock Ji checks before school
e(193,46,10,10,'d3956c')
for radius,c in [(10,ink),(9,teal),(8,deep),(7,cream)]:e(192,45,radius,radius,c)
for x,y in [(192,39),(198,45),(192,51),(186,45)]:b(x,y,1,1,dk)
l([(189,47),(192,45),(196,41)],ink)
e(192,45,1,1,'ef7150')
# stationery
shelf(101,24,72,40)
for x in [106,114,122,130,138]:
 h=R(12,20);b(x,59-h,7,h,pick(colors));b(x+1,60-h,1,h-2,cream);b(x+3,60-h,3,5,cream)
for x in range(150,168,3):
 h=R(17,24);b(x,59-h,2,h,pick(colors));b(x,58-h,2,2,cream);b(x,57-h,1,1,ink)
frame(148,47,21,13,[ink,teal,'54b2ad']);star(158,53,cream)
b(103,59,68,2,light)
# cooler
frame(268,24,40,75,[ink,teal,'64ada3',cream,'4e7181'])
b(271,27,34,7,'57a9a9')
for x in [277,287,297]:star(x,30,cream)
for y in [51,69,87]:
 for x in range(274,301,7):bottle(x,y,pick(colors))
 b(272,y,32,3,cream);b(272,y+3,32,1,'345369')
b(287,34,2,58,cream);b(285,58,1,10,ink);b(289,58,1,10,ink)
# countertop
b(16,118,94,20,'c08866')
frame(15,112,93,24,[ink,wood,light,soft])
for x in range(18,105,7):b(x,116,1,17,wood)
frame(13,108,97,11,[ink,wood,light,'ffda8d'])
b(14,116,94,1,soft)
frame(41,120,43,13,[dk,light,teal])
# Change tray
frame(52,109,18,7,[dk,teal,'93d6be',deep])
b(54,111,12,1,'64ada3')
b(65,112,3,2,gold)
# cash register
frame(74,102,22,12,[ink,deep,'6c9a90'])
frame(76,96,18,10,[ink,'659f8a',deep])
b(79,99,12,4,'b0e6a9')
for y in [107,110]:
 for x in range(77,91,4):b(x,y,3,2,cream)
b(91,107,3,5,'fd875a');b(84,92,7,5,cream);b(85,93,5,1,wood);b(85,95,3,1,wood)
# candy jar
for x in [23,35]:
 frame(x,98,11,15,[dk,cream,'ffcd8f'])
 for j in range(8):e(x+R(3,7),R(103,110),1,1,pick(colors))
 b(x-1,98,13,3,teal);b(x+3,96,5,2,deep)
# entry
frame(127,177,66,18,[dk,'a96953',light,'ce7050'])
for x in range(134,190,7):b(x,181,2,10,'df8658')
for x in [20,297]:
 for a in [-8,-4,3,8,0]:
  y=151-R(0,8)
  l([(x,158),(x+a,y)],deep,2)
  e(x+a,y,4,5,deep);e(x+a-1,y-1,3,4,leaf);b(x+a-2,y-3,2,2,'b5d578')
 frame(x-7,156,15,10,[dk,wood,soft]);frame(x-9,154,19,5,[dk,light])
im.save('assets/bg/after_school_store.png')