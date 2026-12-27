# -*- coding: utf-8 -*-
"""根据可辨认的轮廓生成交互贴纸，各图形不依赖字体或网络。"""
from pathlib import Path
from math import sin,cos,pi
ROOT=Path(__file__).resolve().parents[2]/'cloud/assets/icons'
ROOT.mkdir(parents=True,exist_ok=True)
C={'berry':('FF99AA','DE496F'),'ink':('827197','462D5B'),'teal':('73E2CA','239DAB'),
   'gold':('FFF0A5','F3A037'),'sky':('A8E4FF','5296E6'),'leaf':('CAF295','58B687'),
   'plum':('D4B5FF','8864CF'),'bread':('FFDC89','CB733C'),'snow':('FFFCF1','FFE8D8'),
   'ivory':('FFFFFF','FAEFFF'),'rose':('FFC3DF','F467A1')}
defs='<defs>'+''.join(f'<linearGradient id="{k}" x1="0" y1="0" x2="0.18" y2="1"><stop offset="0" stop-color="#{v[0]}"/><stop offset="1" stop-color="#{v[1]}"/></linearGradient>' for k,v in C.items())+'</defs>'
S='#633957'
P='#FFFFFF'
def pigment(a):return f'url(#{a})' if a in C else a
def shape(element,fill,stroke=S,thick=4):
    return f'<{element} fill="{pigment(fill)}" stroke="{pigment(stroke)}" stroke-width="{thick}" stroke-linejoin="round" stroke-linecap="round"/>'
def ellipse(x,y,a,b,c,s=S,w=4):
    return shape(f'ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}"',c,s,w)
def c(x,y,r,f,s=S,w=4):return ellipse(x,y,r,r,f,s,w)
def box(x,y,w,h,r,f,s=S,n=4):
    return shape(f'rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"',f,s,n)
def path(d,f='none',s=S,w=4):return shape('path d="'+d+'"',f,s,w)
def group(shapes,move):return f'<g transform="{move}">{shapes}</g>'
def rot(a,d,x=64,y=64):return group(a,f'rotate({d} {x} {y})')
def repeat(a,n,x=64,y=64):return ''.join(rot(a,360*i/n,x,y) for i in range(n))
def tiny(obj,x,y,r):return group(obj,f'translate({x} {y}) scale({r}) translate(-64 -64)')
def star(x=64,y=65,r=52,b=.54,n=5,col='gold',s=S,w=4):
    return path('M'+' L'.join(f'{x+sin(i*pi/n)*r*(b if i%2 else 1):.2f} {y-cos(i*pi/n)*r*(b if i%2 else 1):.2f}' for i in range(n*2))+'Z',col,s,w)
def shine(x,y,z=9):return ellipse(x,y,z,z*.57,'#FFFFFF','none',0)
A={}
A['star']=star()+path('M49 51L59 48L65 34',s='#FFF9DE',w=5)
A['sun']=repeat(box(60,8,8,16,4,'gold','#B66540',2),8)+c(64,64,34,'gold','#B66540',4)+shine(53,50)
A['moon']=path('M85 15C48 10 19 33 18 66C17 101 54 127 88 109 Q107 99 111 82 C67 98 43 37 85 15Z','gold','#A95E53')+star(94,46,20,.45,4,'plum')
A['leaf']=path('M23 98Q8 45 102 16Q122 111 47 106Q37 105 23 98Z','leaf','#3D7766')+path('M11 114Q36 82 81 44 M40 80L40 63 M58 64L78 65',s='#3B8865',w=7)+path('M44 55L67 36',s='#E8FFAE',w=6)
A['flower']=repeat(ellipse(64,39,20,28,'berry','#A73E68',3),5)+c(64,64,22,'gold','#9F5352',3)+shine(59,56,7)
A['heart']=path('M64 110Q1 72 14 39C24 13 53 16 64 40C78 14 106 15 115 40Q127 73 64 110Z','berry','#AD3A61')+path('M25 54 Q24 34 40 34',s='#FFDFDF',w=7)
A['cloud']=path('M27 96C2 95 1 60 26 56C20 25 70 14 81 44C92 33 108 48 105 63C130 70 120 97 99 97Z','ivory','#6784AA',5)+path('M36 56Q40 40 54 41',s=P,w=6)
A['ticket']=rot(path('M16 28H112Q119 28 119 35V52C96 52 96 76 119 76V93Q119 100 112 100H16Q9 100 9 93V76C30 76 30 52 9 52V35Q9 28 16 28Z','gold','#8B5051')+path('M84 33V40 M84 50V56 M84 68V74 M84 84V92',s='#C57149',w=4)+star(50,64,23,.54,5,'berry','#9A4867',3),-17)
A['soap']=rot(box(13,54,93,50,21,'rose','#9F4E77')+box(17,52,83,34,16,'ivory','#C16087',3)+tiny(A['flower'],58,69,.28),-9)+c(80,35,15,'sky','#5294B6',3)+c(110,51,10,'ivory','#5294B6',3)+c(42,26,8,'ivory','#5294B6',3)+shine(76,29,5)
A['note']=box(11,29,106,74,11,'snow')+path('M13 93L49 64 M116 94L80 64',s='#BF8069',w=3)+path('M14 38L56 73Q64 80 72 73L114 38', 'ivory',S,4)+tiny(A['flower'],64,72,.36)
A['book']=path('M8 27Q38 13 64 32Q92 13 120 27V106Q93 94 64 109Q40 93 8 106Z','teal')+path('M16 20Q43 14 64 29Q87 14 112 20V95Q84 85 64 104Q42 85 16 95Z','ivory')+path('M64 31V102 M29 40L50 43M29 53L48 56 M29 66L49 69',w=3)+tiny(A['heart'],89,57,.34)
A['bow']=path('M60 61L23 102L43 101L49 113L65 73L81 113L86 101L106 103L72 61','berry')+path('M65 60Q9 -7 10 56Q10 96 63 65Q118 96 118 56Q119 -7 65 60Z','rose')+path('M34 51L54 60 M94 51L74 60',s='#A44969',w=4)+c(64,60,16,'gold')
A['hat']=ellipse(64,86,56,21,'gold')+path('M26 80C25 9 104 9 102 80Q64 101 26 80Z','gold')+path('M26 66Q64 83 102 66V81Q64 98 26 81Z','teal')+tiny(A['flower'],91,70,.38)
A['dress']=path('M51 13Q64 35 77 13L102 31L92 51L81 47L80 62Q101 75 111 100Q63 127 16 100Q27 74 48 62L47 47L36 51L26 31Z','rose')+path('M26 33L37 49 M91 49L101 33M28 93Q67 114 100 93',s='#FFE9CC',w=5)+box(45,53,38,11,5,'gold',S,2)+tiny(A['bow'],64,59,.29)
A['wing']=path('M17 95Q7 39 109 14Q119 36 87 49L105 46Q105 71 76 71L89 75Q68 102 45 95L25 109Z','sky')+path('M31 89L76 43',s='#FFF7FF',w=8)
A['butterfly']=path('M56 75C-6 30 17 136 57 89L64 72L72 89C111 136 135 30 72 75Z','teal')+path('M59 64C15 -27 -23 68 53 76L73 76C148 68 114 -26 67 64Z','plum')+path('M64 52Q56 27 49 26M64 52Q72 27 79 26',w=3)+ellipse(64,69,8,29,'gold')+c(31,48,8,'snow',S,2)+c(97,48,8,'snow',S,2)
A['spool']=rot(box(33,22,62,83,8,'berry')+box(22,13,84,21,10,'bread')+box(22,93,84,21,10,'bread')+path('M36 57L91 44 M36 73L91 60 M36 89L91 76',s='#FFE3AE',w=5),18)
A['basket']=path('M28 60Q34 -18 101 57',s=S,w=14)+path('M28 60Q34 -18 101 57',s='#EFAB5B',w=7)+path('M16 54H112L99 103Q64 116 29 103Z','bread')+box(11,50,106,16,7,'gold')+path('M39 70L43 97 M57 70V100 M75 70L72 98 M93 70L86 97',s='#AE5B45',w=4)+tiny(A['bow'],87,57,.37)
A['cup']=ellipse(97,59,19,19,'ivory')+c(96,59,9,'none',S,3)+path('M14 36H96Q92 94 62 98H49Q20 93 14 36Z','teal')+ellipse(55,36,41,11,'bread')+tiny(A['heart'],55,68,.31)+box(11,96,100,10,5,'ivory')
A['bread']=rot(path('M15 60C17 34 65 23 95 33C133 45 121 102 79 102H39Q3 99 15 60Z','bread')+path('M38 45L43 60M60 39L65 56M82 38L88 54',s='#FFF0C1',w=8)+path('M24 79Q54 97 104 79',s='#C8683C',w=3),-20)
A['berry']=path('M63 112Q15 79 24 48Q28 27 63 34Q100 26 105 52Q110 79 63 112Z','berry')+star(64,33,29,.49,5,'leaf','#366F64',3)+''.join(ellipse(x,y,2.5,4,'#FFF8B5','none',0) for x,y in [(41,59),(63,64),(88,59),(53,78),(75,78),(63,93)])
A['box']=box(19,36,91,72,10,'teal')+box(13,30,103,31,10,'sky')+box(53,30,22,77,4,'gold','#9A6455',3)+tiny(A['bow'],64,30,.52)+c(64,64,11,'gold')
A['drop']=path('M64 10Q21 52 23 80C27 132 100 126 105 80Q107 50 64 10Z','sky','#4261A6',5)+path('M47 54Q33 71 43 84',s=P,w=9)
A['snow']=repeat(path('M64 65V12M49 22L64 35L79 22',s='#558BCE',w=9),6)+c(64,64,14,'ivory','#8364C7',4)
A['map']=path('M11 34L45 20L82 33L117 20V96L82 108L45 94L11 107Z','leaf')+path('M45 20L82 33V108L45 94Z','gold')+path('M25 79L43 61L65 80L91 50',s='#A95562',w=6)+star(93,50,20,.55,5,'rose')
A['gear']=repeat(box(54,9,20,33,5,'sky'),8)+c(64,64,40,'sky')+c(64,64,18,'ivory')+c(64,64,9,'teal',S,2)
A['chair']=box(28,16,72,72,26,'rose')+box(26,76,12,37,5,'bread')+box(90,76,12,37,5,'bread')+box(16,64,96,25,12,'berry')+tiny(A['flower'],64,42,.34)
A['clock']=c(64,65,50,'plum')+c(64,65,39,'snow')+path('M64 37V65L82 74',s=S,w=7)+c(64,65,6,'gold')+repeat(c(64,18,3,'#FFDC84','none',0),4)
A['paw']=path('M64 53C43 53 9 108 42 107Q64 100 86 107C119 108 85 53 64 53Z','bread')+''.join(rot(ellipse(x,y,11,15,'bread'),a,x,y) for x,y,a in [(20,52,-24),(48,31,-9),(80,31,9),(108,52,24)])
A['umbrella']=path('M64 13V101 Q78 122 88 101',s=S,w=8)+path('M9 71Q17 20 64 20Q110 20 119 71Q102 59 83 71Q64 59 45 71Q25 59 9 71Z','rose')+path('M45 70Q45 40 64 21Q82 40 83 70Q64 59 45 70Z','ivory',S,3)
A['ribbon']=path('M13 103Q111 86 94 37C81 -5 8 38 35 64Q53 82 106 92',s=S,w=22)+path('M13 103Q111 86 94 37C81 -5 8 38 35 64Q53 82 106 92',s='#EB6388',w=13)+tiny(A['bow'],70,72,.43)
A['robot']=path('M64 16V38',w=6)+c(64,17,10,'gold')+box(10,49,108,33,8,'gold')+box(20,32,88,71,20,'sky')+box(30,45,68,44,16,'ivory')+c(48,64,5,S)+c(80,64,5,S)+path('M56 76Q64 83 72 76')
A['bridge']=path('M19 81Q64 32 109 81M19 58V89M109 58V89',s='#934E50',w=13)+path('M10 99Q29 90 48 98T85 98T118 98',s='#54BBDA',w=11)+star(64,28,19,.53,5,'gold')
A['hand']=path('M42 75V34Q50 24 56 34V21Q65 11 72 21V29Q81 17 87 29V43Q99 31 103 45V77Q101 112 70 112Q47 115 34 90L16 65Q15 51 28 56Z','gold')+path('M56 32V56M72 30V57M87 40V61',w=3)+tiny(A['heart'],71,82,.3)
A['yes']=c(64,64,49,'leaf')+c(46,50,5,S)+c(82,50,5,S)+path('M37 69Q65 75 91 69Q65 112 37 69Z','#9F4568',S,4)
# 保留心事与愿意分享都能得到正面反馈，保留用闭着嘴的微笑。
A['no']=c(64,64,49,'plum')+path('M34 53Q45 45 54 54 M75 54Q85 45 95 53 M49 75Q64 82 79 75',w=6)+ellipse(36,67,8,4,'#ffbdc1','none',0)+ellipse(92,67,8,4,'#ffbdc1','none',0)

# 航向和界面图标共用贴纸笔触。返回、暂停等操作不与关卡里的道具混用。
A['back']=path('M85 21L40 64L85 107',s=S,w=17)
A['arrow']=rot(A['back'],180)
A['play']=path('M36 22Q36 14 46 19L107 59Q114 64 107 69L46 109Q36 114 36 105Z','snow','#A94947',5)
A['home']=path('M25 49L65 16L103 50V106H75V80H53V106H25Z','snow')+path('M11 57L64 12L117 57L105 71L64 34L22 71Z','berry')
A['lock']=path('M34 64V43C34 4 94 4 94 43V64',s='#715673',w=13)+box(19,48,90,64,15,'plum')+c(64,75,10,P,P,0)+path('M64 80V93',s=P,w=8)
A['check']=path('M17 64L48 94L109 31',s='#268579',w=20)
A['close']=path('M30 30L98 98 M30 98L98 30',s=S,w=17)
A['hint']=path('M43 85V79C4 46 35 12 64 12C99 12 120 51 85 79V85Z','gold')+box(44,85,40,19,7,'plum')+path('M57 112H72 M49 52L64 67L79 52M64 68V84',w=5)
A['sound']=path('M13 44H34L61 18V110L34 84H13Z','teal')+path('M80 44Q99 64 80 84 M94 28Q133 64 94 100',s=S,w=9)
A['mute']=path('M13 44H34L61 18V110L34 84H13Z','teal')+path('M79 47L112 81M112 47L79 81',s='#D54368',w=10)
A['switch']=path('M24 52Q52 14 105 48M106 79Q79 115 23 82',s=S,w=10)+path('M83 53L112 55L102 23Z M42 73L13 73L24 105Z','berry',S,3)
A['repeat']=path('M43 28A42 42 0 1 1 24 73',s='#8455AB',w=14)+path('M50 9L19 37L59 49Z','plum')
A['parent']=c(40,43,23,'plum')+c(88,56,17,'gold')+path('M7 108C8 48 76 48 76 108Z','plum')+path('M60 108C62 63 114 63 120 108Z','gold')
A['return']=path('M102 94V78Q102 47 75 47H49 M50 22L23 47L50 73',s=S,w=13)
A['film']=box(16,28,96,74,12,'plum')+tiny(A['play'],59,64,.6)
A['skip']=path('M29 24L84 64L29 105Z','plum')+path('M98 26V102',w=10)
A['up']=rot(A['back'],90)
A['pause']=box(28,24,25,82,9,'berry')+box(75,24,25,82,9,'berry')
A['crown']=path('M14 34L44 57L64 18L83 57L114 34L101 97H27Z','gold')+box(25,88,78,14,6,'bread')+tiny(A['star'],64,69,.255)+c(14,34,6,'rose')+c(64,18,7,'rose')+c(114,34,6,'rose')
A['color']=path('M66 12C114 14 137 86 93 77Q66 72 76 102Q80 115 60 115A51 51 0 1 1 66 12Z','snow')+''.join(c(x,y,10,h,S,2) for x,y,h in [(36,47,'rose'),(62,33,'teal'),(89,48,'gold'),(32,79,'sky')])
A['stamp']=c(64,64,47,'gold')+c(64,64,37,'ivory',S,3)+tiny(A['flower'],64,64,.51)
A['bird']=ellipse(63,69,43,39,'teal')+path('M33 42Q39 17 58 24Q86 12 93 42Z','sky')+c(49,63,5,S)+c(76,63,5,S)+path('M53 76Q64 64 75 76L64 83Z','gold')+tiny(A['flower'],37,39,.23)
A['spark']=star(63,68,50,.38,4,'gold','#FFF6CE')+star(101,25,18,.40,4,'snow',P,1)
A['page']=path('M22 19H82L108 44V109H22Z','ivory')+path('M82 19V44H108','gold')+tiny(A['flower'],62,70,.51)
A['heartline']=A['heart'].replace('url(#berry)','#FFF0F3')
A['boot']=path('M36 25H82V68Q123 71 111 100H24V67L36 67Z','rose')+box(25,19,65,24,9,'snow')+box(20,91,95,12,4,'plum')
A['folder']=box(11,26,107,81,12,'bread')+box(8,38,112,69,10,'gold')+tiny(A['note'],64,73,.45)
A['sleep']=tiny(A['moon'],55,64,.73)+star(94,79,16,.45,4,'gold')
# 款式、镶边和色块沿用三维服装。缩略图不再将同一张粉色图标乘上不同的颜色。
for k,(bodice,hem,trim) in enumerate([
    ('#32AFAB','#79E1C1','#FECC85'),('#E95074','#FF93A0','#FFE0AE'),
    ('#7F67C2','#BCA4F6','#FFD289'),('#DF8332','#FAD167','#E85363'),
    ('#3972B7','#7CBFFF','#ABF1F3'),('#B9568A','#F8A5C9','#8DE8DD')]):
    sleeve=ellipse(34,29,12,15,'snow',S,3)+ellipse(94,29,12,15,'snow',S,3)
    top=path('M51 12Q64 29 77 12L93 22L82 43L83 57H45L46 43L35 22Z',bodice,S,3.7)
    skirt=path('M45 53H83Q105 68 115 102Q68 128 13 102Q22 69 45 53Z',hem,S,3.7)
    layer=path('M44 54H84Q102 66 109 88Q101 98 92 92Q81 103 71 97Q63 103 52 98Q39 102 31 94Q22 96 19 87Q26 67 44 54Z',bodice,S,2.4)
    if k in (1,3,5):
        layer+=''.join(path(f'M{x} 54q-13 21 1 27q11-6 10-25Z',trim if k==1 else ('#FFDEED' if k==5 else hem),S,1.3) for x in (43,54,65,76))
    if k==0: layer+=tiny(A['flower'],79,81,.25)
    elif k==2: layer+=''.join(star(x,y,7,.45,5,'gold',P,1) for x,y in [(39,81),(66,72),(90,85)])
    elif k==3: layer+=tiny(A['flower'],47,83,.29)
    elif k==4: layer+=path('M27 78Q65 92 101 78 M35 68Q64 80 93 68',s=P,w=4)
    belt=box(42,48,44,11,5,trim,S,2)+tiny(A['bow'],64,54,.24)
    collar=path('M50 14Q46 29 64 32Q82 29 78 14Q64 26 50 14',P,S,2)
    A['outfit'+str(k)]=sleeve+top+skirt+layer+belt+collar
A['garland']=''.join(tiny(A['flower'],x,y,.31) for x,y in [(22,59),(37,40),(63,32),(91,39),(106,56)])+path('M21 67Q62 110 107 64',s='#4c9f76',w=8)
# 故事道具。主轮廓区别明显，低龄孩子不用读字或分辨相近色相。
for tag,shape_name,edge in [('petalticket','flower','gold'),('moonticket','moon','sky'),('starticket','leaf','teal')]:
    A[tag]=path('M12 22H95Q106 29 116 20V48L99 64L116 80V106H12V78Q31 64 12 50Z',edge)+path('M86 28V36 M86 45V54 M86 65V73 M86 82V94',w=3)+tiny(A[shape_name],54,62,.55)
A['sofa']=box(20,21,88,85,26,'teal')+ellipse(28,72,19,28,'leaf')+ellipse(99,72,19,28,'leaf')+box(24,70,78,28,11,'teal')+tiny(A['cloud'],64,48,.51)
A['stool']=path('M29 110L46 47H82L99 110H87L71 68H57L41 110Z','bread')+ellipse(64,47,52,21,'gold')
A['bench']=box(11,28,106,26,7,'bread')+path('M26 54V106M102 54V106',w=9)+box(8,64,112,22,6,'gold')
A['towel']=box(23,12,83,103,12,'sky')+box(9,19,87,82,9,'ivory')+path('M16 85H89 M16 76H89',s='#50BABC',w=5)+tiny(A['drop'],53,47,.38)
A['awake']=c(64,64,49,'gold')+ellipse(46,55,6,10,S)+ellipse(82,55,6,10,S)+path('M52 79Q64 88 76 79',w=5)
A['sleeping']=c(64,64,49,'plum')+path('M34 54Q45 66 55 54M73 54Q84 66 95 54 M56 80Q64 74 72 80',w=5)+tiny(A['moon'],95,25,.34)
A['bud']=path('M52 110Q83 20 40 44',s='#539866',w=8)+tiny(A['leaf'],82,83,.52)+path('M9 68C8 20 67 11 67 61L56 58L47 75L32 62L18 77Z','rose')
A['bloom']=path('M67 114L63 61',s='#539866',w=8)+tiny(A['leaf'],86,86,.58)+tiny(A['flower'],59,43,.86)
A['carpet']=path('M14 53L73 35L115 58L56 90Z','plum')+path('M25 56L71 43L100 57L56 80Z','rose',P,3)+path('M14 55L7 64 M27 65L20 75 M43 77L34 87 M57 88L50 99 M85 47L91 36 M101 53L108 42 M114 58L120 51',s='#ED9B3A',w=5)
A['delivery']=A['carpet']+tiny(A['basket'],69,40,.64)
A['hanger']=path('M50 32C49 4 94 15 72 39L64 46V53L119 89H9L64 53',s=S,w=9)+path('M50 32C49 4 94 15 72 39L64 46V53L119 89H9L64 53',s='#FFB94C',w=4)
A['display']=A['hanger']+tiny(A['dress'],64,80,.75)
A['shelf']=box(10,22,108,86,8,'bread')+box(18,30,92,69,5,'snow')+path('M8 18H120 M12 113H116',s=S,w=7)
A['filled']=A['shelf']+tiny(A['box'],64,67,.69)
A['stage']=path('M10 20H118V100H10Z','gold')+path('M10 20H49Q51 65 27 82L37 102H10ZM118 20H79Q77 65 101 82L91 102H118Z','berry')+box(4,96,120,15,5,'bread')+tiny(A['star'],64,51,.36)
A['sunwindow']=box(3,3,122,122,14,'sky','#ffd583',4)+c(64,64,54,'plum',S,3)+repeat(ellipse(64,30,16,19,'rose','#FFDE8C',3),8)+c(64,64,30,'ivory','#FFE296',4)+tiny(A['sun'],64,64,.49)
A['sparkleaf']=tiny(A['leaf'],64,78,.90)+star(47,37,24,.37,4,'gold',P,3)
A['tap']=path('M10 41H67V24H42V11H95V24H77V41H89Q116 41 116 71V77H93V72Q93 63 84 63H10Z','sky')+tiny(A['drop'],102,97,.34)
A['keepcard']=box(15,14,97,79,15,'plum')+tiny(A['moon'],64,45,.62)+path('M9 57L64 87L119 57V109H9Z','ivory')+path('M10 107L47 79 M118 107L80 79',s=S,w=3)+tiny(A['heart'],65,91,.26)
A['sharecard']=box(23,11,85,73,13,'gold')+tiny(A['sun'],65,47,.56)+path('M9 82L34 76L56 82L87 79Q96 82 87 91L68 96L102 80Q125 74 116 89L81 111Q68 118 55 112L28 105L9 111Z','snow')+path('M9 80L24 77L31 110L9 114Z','teal')
for name,value in A.items():
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="224" height="224" viewBox="0 0 128 128">{defs}{value}</svg>'
    (ROOT/(name+'.svg')).write_text(svg)
# 适配启动器外缘裁剪，花朵轮廓留在正中。主题图标只读取不透明度。
for fname,art in [('launcher',A['flower']),('mono',A['flower'])]:
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="432" height="432" viewBox="0 0 200 200">{defs}<g transform="translate(36 36)">{art}</g></svg>'
    (ROOT/(fname+'.svg')).write_text(svg)
print('生成交互贴纸',len(A))
