# -*- coding: utf-8 -*-
"""Blender 后台运行。用旋转曲面、扫掠管和独立关节生成可拆换的玩具角色。"""
from pathlib import Path
from math import sin,cos,sqrt,pi,radians
import bpy, sys, math, json
from mathutils import Vector,Matrix,Euler
P=Path(__file__).resolve()
work=P.parents[2]/'build/cloud-source'
work.mkdir(exist_ok=True, parents=True)
dest=P.parents[2]/'cloud/assets/models'
dest.mkdir(parents=True,exist_ok=True)
TAU=2*pi
Z=Vector((0,0,1))
summary={}
GOLD='F7AD48'
LEMON='FFE3A1'
WHITE='FFF6E7'
INK='492538'
IRIS='B35332'
BLOSSOM='F8678C'
SKIN='FFD2B6'
BLUSH='F58984'
TEAL='34B3AD'
VIOLET='8C77D6'

def linear(color):
    def one(v):
        k=int(v,16)/255
        return k/12.92 if k<.04045 else ((k+.055)/1.055)**2.4
    return tuple(one(color[i:i+2]) for i in (0,2,4))+(1.,)

# 一个关节上的同类细节合并成单个网格，顶点颜色可由引擎换色。
class Shell:
    def __init__(self,name,parent=None,pivot=(0,0,0)):
        self.name=name
        self.pivot=Vector(pivot)
        self.parent=parent
        self.group=bpy.data.objects.new(name,None)
        bpy.context.collection.objects.link(self.group)
        if parent:
            self.group.parent=parent.group
        self.group.location=self.pivot-(parent.pivot if parent else Vector())
        self.v=[];self.f=[];self.col=[]
        nodes.append(self)

    def grid(self,rows,color,inv=False):
        n=len(rows[0]);j=len(self.v)
        rgba=linear(color)
        for i,line in enumerate(rows):
            self.v.extend([tuple(Vector(q)-self.pivot) for q in line])
            self.col.extend([rgba]*n)
            if not i: continue
            for k in range(n):
                a=j+(i-1)*n+k;b=j+(i-1)*n+(k+1)%n
                face=(a,b,b+n,a+n)
                self.f.append(face[::-1] if inv else face)
    def ball(self,p,r,color,n=14,m=9,rot=(0,0,0)):
        if isinstance(r,(int,float)):r=(r,r,r)
        x,y,z=r
        mat=Euler(tuple(radians(a) for a in rot),'XYZ').to_matrix()
        v=Vector(p)
        # 避免极点重合产生无效切线。
        rows=[]
        for k in range(m+1):
            t=-pi/2+.0008+(pi-.0016)*k/m
            rows.append([v+mat@Vector((x*cos(TAU*j/n)*cos(t),y*sin(TAU*j/n)*cos(t),z*sin(t))) for j in range(n)])
        self.grid(rows,color)
    def lathe(self,profile,color,n=32,fold=0,lobes=10,round_hem=0):
        rows=[]
        for i,a in enumerate(profile):
            z,rx,ry,cy=a[:4]
            w=a[4] if len(a)>4 else 1.
            line=[]
            for j in range(n):
                t=TAU*j/n
                f=1+w*fold*cos(lobes*t)
                line.append((rx*cos(t)*f,cy+ry*sin(t)*f,z+w*round_hem*cos(lobes*t)))
            rows.append(line)
        self.grid(rows,color)
    def curve(self,points,r,color,n=8,loop=False):
        pts=[Vector(x) for x in points]
        radii=r if isinstance(r,list) else [r]*len(pts)
        rows=[]; prev=None
        for i,c in enumerate(pts):
            t=(pts[(i+1)%len(pts) if loop else min(len(pts)-1,i+1)]-pts[i-1 if i>0 or loop else 0]).normalized()
            if prev is None:
                h=Z if abs(t.z)<.92 else Vector((0,1,0))
            else:h=prev
            a=(h-t*h.dot(t)).normalized()
            b=t.cross(a).normalized()
            prev=a
            rows.append([c+(a*cos(TAU*k/n)+b*sin(TAU*k/n))*radii[i] for k in range(n)])
        if loop:rows.append(rows[0])
        self.grid(rows,color)
    def band(self,z,rx,ry,r,color,y=0,pleat=0,hem=0,n=40,lobes=10):
        def point(t):
            f=1+pleat*cos(lobes*t)
            return (rx*f*cos(t),y+ry*f*sin(t),z+hem*cos(lobes*t))
        self.curve([point(TAU*j/n) for j in range(n)],r,color,7,True)
    def daisy(self,p,r,col=WHITE,center=GOLD,count=5):
        x,y,z=p
        for i in range(count):
            a=TAU*i/count
            self.ball((x+r*.55*sin(a),y,z+r*.55*cos(a)),(r*.34,r*.26,r*.50),col,10,6,(0,a*180/pi,0))
        self.ball((x,y-r*.28,z),r*.35,center,10,6)
    def bow(self,p,r,col,core=GOLD):
        x,y,z=p
        for side in (-1,1):
            self.ball((x+side*.56*r,y,z+r*.10),(r*.63,r*.27,r*.43),col,12,7,(0,-side*18,0))
            self.ball((x+side*.33*r,y+.03*r,z-.47*r),(r*.24,r*.13,r*.58),col,10,6,(0,-side*25,0))
        self.ball((x,y-r*.23,z),(.33*r,.20*r,.32*r),core)
    def finish(self):
        if not self.v: return
        mesh=bpy.data.meshes.new(self.name+'_geo')
        mesh.from_pydata(self.v,[],self.f)
        mesh.update()
        mesh.polygons.foreach_set('use_smooth',[True]*len(mesh.polygons))
        col=mesh.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT')
        col.data.foreach_set('color',[v for row in self.col for v in row])
        mesh.color_attributes.active_color=col
        mesh.materials.append(material)
        ob=bpy.data.objects.new(self.name+'_mesh',mesh)
        bpy.context.collection.objects.link(ob)
        ob.parent=self.group

def start():
    global material,nodes
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    nodes=[]
    material=bpy.data.materials.new("SugarGlass")
    material.use_nodes=True
    nt=material.node_tree
    colors=nt.nodes.new('ShaderNodeVertexColor'); colors.layer_name='Tint'
    p=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
    nt.links.new(colors.outputs['Color'],p.inputs['Base Color'])
    p.inputs['Roughness'].default_value=.72

def finish(name):
    for n in nodes:n.finish()
    summary[name]=dict(vertices=sum(len(n.v) for n in nodes),parts=[dict(node=n.name,triangles=len(n.f)*2) for n in nodes])
    bpy.ops.wm.save_as_mainfile(filepath=str(work/(name+'.blend')),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(dest/(name+'.glb')),export_format='GLB',export_yup=True,
        export_vertex_color='MATERIAL',export_normals=True,export_animations=False,export_texcoords=False)

def smile(part,center,w=.093,s=.039):
    x,y,z=center
    part.curve([(x+w*i/6,y+.006*abs(i/6),z-s*(1-(i/6)**2)) for i in range(-6,7)], [.006]+[.014]*11+[.006],INK,7)

def hero():
    start()
    root=Shell('PostGirl')
    body=Shell('Torso',root,(0,0,1.23))
    head=Shell('Head',body,(0,0,1.91))
    face=Shell('Eyes',head,(0,-.54,2.38))
    hair=Shell('Hair',head,(0,.06,2.60))
    # 腰部、颈部和脸颊的曲线为同一组尺寸，抬手时肩膀与领口仍相接。
    body.ball((0,0,1.90),(.143,.143,.23),SKIN)
    body.lathe([(1.02,.17,.12,0),(1.21,.274,.195,0),(1.4,.262,.189,0),(1.63,.324,.22,0),(1.76,.33,.184,0),(1.84,.15,.125,0),(1.85,.01,.01,0)],WHITE)
    head.ball((0,-.02,2.494),(.665,.587,.673),SKIN,40,28)
    head.ball((0,-.609,2.34),(.036,.029,.024),'FAB699')
    smile(head,(0,-.574,2.27),.093,.041)
    # 明亮的虹膜、瞳孔、眼睑和反光分别塑形，眨眼只缩放眼组。
    for side in (-1,1):
        vec=lambda x,y,z:(side*x,y,z)
        head.ball(vec(.629,.012,2.39),(.108,.086,.137),SKIN)
        head.ball(vec(.66,-.062,2.39),(.055,.021,.077),'FFAC96')
        head.ball(vec(.667,-.09,2.275),.044,GOLD)
        head.ball(vec(.667,-.095,2.23),(.038,.032,.056),TEAL)
        head.ball(vec(.396,-.488,2.285),(.107,.018,.047),'FF978E',16,9,(0,0,side*28))
        for j in range(3):head.ball(vec(.347+.035*j,-.535+.021*j,2.303+.012*(j%2)),.0095,'FFF6CC',7,4)
        def oval(x,y,z,s,c):
            face.ball(vec(x,y,z),s,c,20,12,(0,0,side*19))
        oval(.249,-.554,2.433,(.154,.062,.177),INK)
        oval(.248,-.567,2.419,(.15,.063,.166),'FFFFFC')
        oval(.239,-.599,2.435,(.119,.048,.147),'572945')
        oval(.236,-.613,2.42,(.101,.048,.133),'955040')
        oval(.231,-.63,2.445,(.084,.045,.111),'351C39')
        oval(.235,-.656,2.344,(.058,.019,.028),'F1A15A')
        face.ball((side*.229-.032,-.677,2.503),(.038,.014,.043),'FFFFFF',12,7)
        face.ball((side*.246+.029,-.666,2.384),.017,'FFFBE8',10,6)
        face.curve([vec(.353,-.552,2.521),vec(.398,-.524,2.56),vec(.438,-.478,2.60)],[.02,.015,.002],INK,7)
        head.curve([vec(.126,-.586,2.692),vec(.201,-.568,2.726),vec(.268,-.538,2.73),vec(.345,-.493,2.705)],[.007,.021,.016,.003],'733D31')
    # 深栗色短卷发与一个高头髻。发饰节点完全独立，方便替换。
    base='6D3540'; glint='AA5451'; honey='C87954'
    hair.ball((0,.17,2.544),(.759,.606,.768),base,30,20)
    hair.ball((0,.23,2.248),(.708,.512,.486),base,26,16)
    for side in (-1,1):
        hair.ball((side*.574,.166,2.30),(.229,.39,.482),base,18,14,(3,-side*11,side*6))
        hair.ball((side*.464,-.287,2.929),(.25,.227,.354),base,20,12,(0,side*24,0))
        hair.curve([(side*.331,-.32,3.081),(side*.532,-.35,2.962),(side*.602,-.32,2.76),(side*.622,-.265,2.49),(side*.592,-.228,2.293),(side*.52,-.241,2.238)],[.106,.168,.124,.095,.066,.007],base,13)
        hair.curve([(side*.526,-.501,2.986),(side*.60,-.446,2.778),(side*.633,-.36,2.55),(side*.593,-.305,2.33)],[.003,.015,.012,.002],glint)
        for j in range(3):
            hair.ball((side*(.24+j*.157),.42-j*.064,2.07+.031*j),(.203,.249,.243),base,14,9)
    for j in range(5):
        x=-.46+.204*j
        hair.ball((x,-.396+abs(x)*.24,3.04+.053*cos(j*1.8)),(.224,.22,.273),base,18,13,(0,-22,0))
    hair.curve([(-.517,-.366,2.764),(-.35,-.429,2.89),(-.154,-.498,2.957),(.049,-.49,3.054),(.19,-.416,3.185),(.22,-.32,3.25)],[.008,.101,.15,.17,.134,.02],base,16)
    hair.curve([(-.418,-.529,2.889),(-.217,-.633,2.983),(-.071,-.663,3.058),(.072,-.609,3.155)],[.004,.017,.019,.002],glint,9)
    hair.ball((.072,.134,3.30),(.388,.375,.322),base,24,16)
    for j in range(7):
        a=TAU*j/7
        hair.ball((.072+.248*cos(a),.134+.227*sin(a),3.353),(.16,.16,.264),base if j%2 else '7A3941',14,10,(0,15,18*j))
    hair.band(3.213,.38,.356,.033,TEAL,.118)
    # 软鞋、手肘和拇指。关节中心放在身体里面。
    for sign,tag in [(-1,'L'),(1,'R')]:
        leg=Shell('Leg'+tag,root,(sign*.175,0,1.03))
        leg.ball((sign*.179,-.002,.614),(.116,.115,.46),SKIN)
        leg.ball((sign*.179,-.003,.366),(.123,.122,.257),WHITE)
        for j in range(9):
            a=TAU*j/9
            leg.ball((sign*.18+.088*cos(a),.088*sin(a),.49),.047,WHITE,8,5)
        leg.ball((sign*.19,-.064,.145),(.153,.238,.121),TEAL,17,10)
        leg.ball((sign*.19,-.062,.071),(.16,.243,.054),'783842',18,8)
        leg.ball((sign*.187,-.155,.21),(.12,.055,.048),LEMON)
        leg.ball((sign*.187,-.193,.234),.04,GOLD)
        arm=Shell('Arm'+tag,body,(sign*.326,0,1.705))
        arm.ball((sign*.438,0,1.485),(.099,.113,.268),SKIN,16,10,(0,-sign*27,0))
        arm.ball((sign*.562,-.048,1.31),(.091,.098,.202),SKIN,16,10,(18,-sign*37,0))
        arm.ball((sign*.685,-.113,1.172),(.112,.105,.131),SKIN,16,11,(0,-sign*23,0))
        arm.ball((sign*.614,-.17,1.177),(.07,.058,.085),SKIN,11,7)
        arm.ball((sign*.367,0,1.652),(.167,.182,.181),WHITE,15,11)
        arm.ball((sign*.425,-.01,1.524),(.133,.137,.043),GOLD,16,8,(0,-sign*27,0))
        arm.ball((sign*.618,-.077,1.241),(.11,.101,.048),TEAL,16,7,(13,-sign*34,0))
    # 两种胸针都只改变解法，独立于衣服。
    clasp=Shell('PinFlower',body,(0,-.268,1.624))
    clasp.daisy((0,-.269,1.626),.104,'FF577C',LEMON)
    clasp=Shell('PinButterfly',body,(0,-.266,1.624))
    for sign in (-1,1):
        for k in (0,1):
            clasp.ball((sign*(.055+.011*k),-.267,1.584+.086*k),(.05,.036,.065+.018*k),'88E5DB' if k else '8E77E4',13,8,(0,sign*31,0))
    clasp.ball((0,-.315,1.633),(.022,.024,.083),GOLD)

    clothes=[('32AFAB','79E1C1','FECC85'),('E95074','FF93A0','FFE0AE'),('7F67C2','BCA4F6','FFD289'),('DF8332','FAD167','E85363'),('3972B7','7CBFFF','ABF1F3'),('B9568A','F8A5C9','8DE8DD')]
    for k,(c,pastel,trim) in enumerate(clothes):
        skirt=Shell('Outfit'+str(k),body,(0,0,1.29))
        width=[.60,.632,.65,.593,.62,.69][k]
        low=[.642,.604,.49,.71,.61,.475][k]
        skirt.lathe([(1.225,.282,.224,0),(1.30,.287,.215,0),(1.43,.281,.205,0),(1.64,.33,.231,0),(1.762,.351,.193,0),(1.805,.251,.161,0),(1.81,.026,.072,0)],c)
        skirt.band(1.325,.288,.217,.056,trim)
        skirt.band(1.35,.313,.227,.017,GOLD)
        for side in (-1,1):
            skirt.ball((side*.119,-.191,1.734),(.133,.046,.081),WHITE,14,7,(0,-side*22,0))
        skirt.bow((0,.236,1.327),.219,trim,LEMON)
        r=width
        pleat=[.043,.073,.063,.059,.048,.05][k]
        hem=[.039,.024,.021,.052,.031,.044][k]
        lobes=8 if k%2 else 10
        def layer(height,top,rad,color,edge):
            skirt.lathe([(height-.015,.012,.012,0,0),
                         (height-.02,rad*.9,rad*.837,0,.98),
                         (height,rad,rad*.915,0,1),
                         (height+.10,rad*.978,rad*.889,0,.9),
                         (height+(top-height)*.52,rad*.825,rad*.745,0,.6),
                         (top-.11,.37,.305,0,.28),(top,.264,.20,0,0)],color,56,pleat,lobes,hem)
            skirt.band(height+.009,rad,rad*.913,.021,edge,0,pleat,hem,56,lobes)
        layer(low,1.324,r,pastel,WHITE)
        skirt.band(low+.069,r*.991,r*.906,.01,GOLD,0,pleat,hem,56,lobes)
        if k==0:
            layer(.827,1.33,.577,c,LEMON)
            skirt.ball((.214,-.45,.982),(.114,.032,.111),WHITE,14,9,(0,0,25))
            skirt.daisy((.223,-.48,.982),.066,BLOSSOM)
        elif k in [1,5]:
            layer(low+.19,1.333,r*.95,c,LEMON)
            for i in range(12):
                a=TAU*i/12
                skirt.ball((.422*cos(a),.392*sin(a),1.113),(.102,.143,.236),trim if k==1 else 'FFDBDE',10,7,(0,-28,a*180/pi))
        elif k==2:
            layer(.829,1.336,.576,c,trim)
            for j in range(14):
                a=j*TAU/14
                skirt.ball((.615*cos(a),.563*sin(a),.721+.05*sin(j*11)),.032,LEMON,8,5)
        elif k==3:
            for j in range(12):
                a=TAU*j/12
                skirt.ball((.411*cos(a),.378*sin(a),1.058),(.102,.128,.242),c,11,7,(0,-31,a*180/pi))
            skirt.daisy((-.173,-.43,1.031),.09,WHITE,trim)
        elif k==4:
            layer(.79,1.328,.59,c,WHITE)
            skirt.band(.887,.58,.524,.019,WHITE,0,.04,hem,56,lobes)
            skirt.band(1.01,.529,.47,.017,trim,0,.031,.023,56,lobes)
        skirt.bow((0,-.269,1.314),.143,c if k%2 else trim,LEMON)
        for j in range(10):
            a=j*TAU/10
            z=low+.108+hem*cos(lobes*a)
            m=r*(.98+pleat*cos(lobes*a))
            skirt.ball((m*cos(a),m*.911*sin(a),z),.026,WHITE,8,5)
    # 额发以上的花冠、贝雷帽、蝴蝶结、花朵和金冠使用同一个旋转中心。
    for k in range(5):
        hat=Shell('Hat'+str(k),head,(0,0,3.15))
        if k==0:
            for j in range(5):
                a=j*.208
                hat.daisy((.546-.60*(1-cos(a)),-.423-.10*sin(a),2.866+.45*sin(a)),.080+(.037 if j==2 else 0),WHITE if j%2 else 'FFD273',GOLD)
        if k==1:
            hat.ball((.19,.007,3.286),(.693,.596,.298),TEAL,30,14,(0,12,0))
            hat.band(3.212,.552,.524,.04,GOLD,.032)
            hat.ball((.172,.027,3.59),.085,LEMON)
            hat.daisy((.421,-.55,3.267),.125,BLOSSOM)
        if k==2:
            hat.bow((.095,-.352,3.34),.374,BLOSSOM,LEMON)
            hat.daisy((.109,-.487,3.354),.101)
        if k==3:
            hat.band(3.11,.605,.558,.028,'75C379')
            for j in range(17):
                a=TAU*j/17
                hat.daisy((.594*cos(a),.56*sin(a),3.127+.034*sin(3*a)),.126,['FFF8D9','F994AB','D0AAFA'][j%3])
        if k==4:
            hat.band(3.28,.405,.397,.053,GOLD)
            hat.band(3.34,.417,.409,.032,LEMON)
            for j in range(7):
                a=TAU*j/7-pi/2
                h=.174 if j else .26
                hat.ball((.401*cos(a),.404*sin(a),3.384),(.057,.128,h),GOLD,14,9,(0,0,a*180/pi))
                hat.ball((.418*cos(a),.423*sin(a),3.39+h),.048,LEMON,10,7)
                hat.ball((.464*cos(a),.459*sin(a),3.375),(.054,.062,.087),TEAL if j else BLOSSOM,12,7,(0,0,a*180/pi))
    finish('courier')

def buddy(who,main,light,dark):
    start()
    root=Shell('PostFriend')
    body=Shell('Torso',root,(0,0,.52))
    head=Shell('Head',body,(0,0,.73))
    eyes=Shell('Eyes',head,(0,-.408,1.027))
    body.ball((0,0,.527),(.397,.336,.408),main,20,13)
    body.ball((0,-.195,.49),(.314,.163,.287),light,16,11)
    head.ball((0,0,1.053),(.557,.448,.498),main,27,18)
    if who=='bird':
        for i in [-1,1]:
            head.ball((.168*i,-.196,1.006),(.322,.282,.325),light,19,12)
        head.ball((0,-.505,.953),(.103,.103,.05),GOLD)
        for j in range(3):
            head.ball((.115*(j-1),.024,1.514+.04*(j%2)),(.089,.078,.182),TEAL,12,9,(-35,(j-1)*22,0))
        head.ball((-.178,.024,1.494),(.425,.404,.137),'40728F',24,12,(0,-16,0))
        head.ball((-.305,.016,1.647),.076,GOLD)
        head.daisy((-.301,-.325,1.522),.082,WHITE)
    elif who=='robot':
        head.ball((0,-.205,1.065),(.509,.279,.38),'EBF7ED',21,13)
        head.curve([(0,0,1.5),(.04,0,1.679),(.105,0,1.731)],.021,GOLD)
        head.ball((.11,0,1.744),.092,BLOSSOM)
        for sign in (-1,1):
            head.ball((.534*sign,0,1.034),(.083,.161,.164),GOLD)
        smile(head,(0,-.481,.906),.067,.022)
    else:
        head.ball((0,-.324,.933),(.293,.148,.182),light,18,10)
        if who!='frog':
            head.ball((0,-.479,.97),(.055,.036,.038),dark)
        smile(head,(0,-.486,.916),.064,.027)
    for i in (-1,1):
        side='L' if i<0 else 'R'
        arm=Shell('Arm'+side,body,(.304*i,0,.579))
        foot=Shell('Leg'+side,root,(.163*i,0,.31))
        arm.ball((i*.394,-.066,.484),(.163,.13,.235),main,15,10,(14,-i*31,0))
        foot.ball((i*.181,-.059,.162),(.143,.175,.119),GOLD if who=='bird' else dark,14,8)
        if who=='frog':
            head.ball((i*.299,-.11,1.427),(.205,.22,.222),main,15,10)
            head.ball((i*.299,-.297,1.427),(.152,.075,.145),light)
            eye=(i*.299,-.365,1.427)
        else:
            eye=(i*.232,-.446 if who in ['robot','bird'] else -.399,1.077)
        x,y,z=eye
        eyes.ball(eye,(.074,.046,.101),INK,16,10)
        eyes.ball((x-.017,y-.046,z+.034),(.024,.009,.027),'FFFFFF',11,6)
        eyes.ball((x+.025,y-.043,z-.04),.012,LEMON,8,6)
        head.ball((i*.34,-.367 if who!='bird' else -.429,.948),(.076,.014,.042),BLUSH,13,7,(0,0,i*23))
        if who=='rabbit':
            head.ball((i*.264,.05,1.621),(.144,.111,.408),main,16,11,(0,i*18,0))
            head.ball((i*.282,-.041,1.654),(.082,.037,.318),'FAADAA',13,9,(0,i*18,0))
        if who=='fox':
            head.ball((i*.409,.008,1.409),(.152,.117,.306),main,15,11,(0,i*22,0))
            head.ball((i*.412,-.084,1.457),(.096,.039,.19),light,12,9,(0,i*22,0))
            head.ball((i*.355,-.13,.897),(.22,.21,.143),light)
        if who=='mouse':
            head.ball((i*.412,.028,1.405),(.251,.125,.253),main,15,12)
            head.ball((i*.418,-.076,1.408),(.182,.039,.173),'F5ADA0',15,10)
        if who=='deer':
            head.ball((i*.50,.019,1.274),(.128,.085,.253),main,15,9,(0,i*57,0))
            head.curve([(i*.24,0,1.422),(i*.32,0,1.653),(i*.295,0,1.792)],[.077,.055,.035],dark)
            head.curve([(i*.315,0,1.587),(i*.434,0,1.697)],[.045,.023],dark)
            for j in range(2):
                head.ball((i*(.082+j*.082),-.322+.048*j,1.394+.017*j),.04,light,9,6)
        if who in ('sunda','lunna'):
            # 云羊姐妹戴同样的卷毛帽，靠太阳和月牙的形状辨别，颜色只作辅助。
            head.ball((i*.496,-.039,1.199),(.225,.103,.135),main,16,10,(0,i*23,0))
            head.ball((i*.538,-.116,1.201),(.136,.049,.069),light,13,8,(0,i*23,0))
    if who in ('sunda','lunna'):
        sun=who=='sunda'
        trim='F7A841' if sun else '7971CA'
        lace='FFE588' if sun else 'CBA2FD'
        for j in range(7):
            a=(j-3)*.391
            head.ball((.46*sin(a),-.12-.095*cos(a),1.069+.404*cos(a)),(.152,.178,.161),light,14,10)
        side=.308 if sun else -.308
        if sun:
            for j in range(8):
                a=j*TAU/8
                head.ball((side+.131*sin(a),-.389,1.399+.131*cos(a)),.039,trim,11,7)
            head.ball((side,-.427,1.399),(.115,.041,.115),GOLD,17,10)
            head.ball((side,-.446,1.399),(.093,.032,.093),LEMON,15,10)
        else:
            points=[(side-.123*cos(t*.254),-.424,1.396+.119*sin(t*.254)) for t in range(-9,10)]
            head.curve(points,[.007+.057*(1-abs(t/9)**1.75) for t in range(-9,10)],GOLD,9)
            head.ball((side+.052,-.425,1.416),.044,LEMON,12,7)
        body.lathe([(.215,.04,.04,0,0),(.232,.431,.372,0,1),(.35,.403,.351,0,.7),(.575,.381,.317,0,0)],trim,40,.06,8,.033)
        body.band(.237,.431,.37,.026,lace,0,.06,.033,40,8)
        for j in range(10):
            a=TAU*j/10
            body.ball((.375*cos(a),.33*sin(a),.492),(.102,.084,.123),lace,10,7)
        body.bow((0,-.379,.64),.128,trim,WHITE)
    if who in ['mouse','fox','rabbit','deer']:
        head.daisy((.341,-.24,1.435),.123,LEMON if who=='mouse' else WHITE,TEAL)
    body.band(.693,.389,.321,.057,trim if who in ('sunda','lunna') else (BLOSSOM if who!='fox' else TEAL))
    body.ball((0,-.352,.621),.067,GOLD)
    if who=='bird':
        body.ball((.203,-.297,.436),(.191,.102,.143),'D8854D',14,9,(0,19,0))
        body.ball((.206,-.38,.471),(.167,.044,.072),LEMON)
    finish(who)
hero()
for kind,palette in {
 'bird':('46B9C4','FFF6E4','3E718C'),
 'rabbit':('FFF0D6','FFFAED','B9686C'),
 'mouse':('B5A3D0','FFEDD7','796598'),
 'fox':('F28B49','FFE9C4','693744'),
 'frog':('8FCC79','FFFACA','478773'),
 'deer':('DE9564','FFEBC5','814730'),
 'sunda':('FFE3C2','FFFAE9','B46447'),
 'lunna':('D8D3FA','F6F0FF','8464A6'),
 'robot':('739AC8','D5EBFA','5B5E91')}.items():
    buddy(kind,*palette)
(work/'节点清单.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2))
print('MODEL_OK',[(k,v['vertices']) for k,v in summary.items()])
