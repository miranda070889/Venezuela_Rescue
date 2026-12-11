import sys,os; sys.path.insert(0,os.path.dirname(__file__))
from comun import *
CAL=(1,.62,.25); FRIA=(.75,.88,1)
def mats():
    global crema,ocre,blanco,teja,vOn,vOff,vFr,madera,conc,conc2,ladr,amar,metal,hoja
    crema=mat('crema',(.80,.60,.30),.8,var=.16,scale=2.5,bump=.15,estira=(1,1,.35))
    ocre=mat('ocre',(.50,.27,.10),.8,var=.2); blanco=mat('blanco',(.80,.76,.68),.7,var=.14,estira=(1,1,.3))
    teja=mat('teja',(.42,.06,.035),.55,var=.22,scale=5,bump=.2,bscale=30)
    vOn=vidrio('vOn',CAL,3.2); vOff=vidrio('vOff',CAL,.25); vFr=vidrio('vFr',FRIA,1.8)
    madera=mat('madera',(.16,.07,.03),.5,var=.3); conc=mat('conc',(.48,.46,.42),.85,var=.22,scale=3,bump=.2,estira=(1,1,.3))
    conc2=mat('conc2',(.30,.29,.28),.85,var=.2); ladr=mat('ladr',(.40,.12,.07),.85,var=.2,scale=6,bump=.2)
    amar=mat('amar',(.78,.52,.10),.75,var=.15,estira=(1,1,.3)); metal=mat('metal',(.25,.26,.28),.4,.7)
    hoja=mat('hoja',(.05,.14,.03),.6,var=.4,scale=8)
def azar(): return random.choice([vOn,vOn,vOn,vFr,vOff])

def catedral():
    grupo(0,0,0,-24)
    # nave
    caja(-1.7,1.7,.3,6.4,0,2.3,crema); prisma(-1.85,1.85,.3,6.5,2.3,3.15,teja)
    caja(-1.75,1.75,.28,6.42,2.2,2.32,blanco); caja(-1.76,1.76,.28,6.45,0,.3,ocre)
    for s,x in(('E',1.7),('W',-1.7)):
        for i in range(6): ventana(s,(x,1.1+i*.95,.75),.36,1.1,vOn,blanco)
        for i in range(7): caja(x-.09,x+.09,.55+i*.95,.75+i*.95,0,2.3,ocre)
    # crucero y gran cupula
    caja(-2.2,2.2,4.0,5.6,0,2.6,crema); prisma(-2.35,2.35,3.9,5.7,2.6,3.2,teja,'x')
    for i in(4.45,5.15): ventana('E',(2.2,i,.8),.4,1.2,vOn,blanco)
    cy=4.8
    torno(0,cy,[(1.12,2.7),(1.12,3.0),(1.0,3.0),(1.0,3.85),(1.14,3.85),(1.14,3.97)],crema,16,False)
    for k in range(16):
        a=2*math.pi*k/16; x,y=1.02*math.cos(a),cy+1.02*math.sin(a)
        elip((x,y,3.42),(.12,.12,.28),vOn)
        tubo((1.08*math.cos(a+.2),cy+1.08*math.sin(a+.2),3.0),(1.08*math.cos(a+.2),cy+1.08*math.sin(a+.2),3.85),.05,.05,blanco)
    torno(0,cy,[(1.1*math.cos(t*math.pi/2/14),3.97+1.2*math.sin(t*math.pi/2/14)) for t in range(14)]+[(.16,5.15)],teja,32)
    for k in range(12):
        a=2*math.pi*k/12
        for t in range(10):
            p=[(1.12*math.cos(q*math.pi/2/10),3.97+1.22*math.sin(q*math.pi/2/10)) for q in(t,t+1)]
            tubo(*[(r*math.cos(a),cy+r*math.sin(a),z) for r,z in p],.035,.035,ocre,8)
    torno(0,cy,[(.24,5.1),(.24,5.2),(.17,5.2),(.17,5.5),(.25,5.5),(.2,5.62),(.08,5.75),(.02,5.8)],blanco,12)
    cruz(0,cy,5.78,.28)
    # fachada
    caja(-1.15,1.15,-.12,.4,0,3.0,crema); caja(-1.2,1.2,-.2,.42,2.9,3.05,blanco); caja(-1.2,1.2,-.18,.42,1.62,1.72,blanco)
    panel([(-1.2,0),(1.2,0),(0,.75)],'S',(0,-.12,3.05),.1,blanco); panel([(-1,.06),(1,.06),(0,.62)],'S',(0,-.22,3.05),.02,crema)
    prisma(-1.2,1.2,-.1,.6,3.05,3.78,teja); cruz(0,-.1,3.76,.42)
    # roseton
    def disco(r,n=32): return [(r*math.cos(2*math.pi*i/n),r*math.sin(2*math.pi*i/n)) for i in range(n)]
    panel(disco(.48),'S',(0,-.12,2.32),.06,blanco); panel(disco(.39),'S',(0,-.12,2.32),.08,vidrio('vit',(1,.4,.2),3))
    for k in range(6):
        a=math.pi*k/6; tubo((-.39*math.cos(a),-.21,2.32-.39*math.sin(a)),(.39*math.cos(a),-.21,2.32+.39*math.sin(a)),.018,.018,blanco,6)
    for x in(-.72,0,.72):
        h=1.25 if x else 1.45
        panel(arco(.62,h+.1),'S',(x,-.12,0),.06,blanco); panel(arco(.46,h),'S',(x,-.12,0),.08,madera)
        panel(arco(.40,.34),'S',(x,-.12,h-.45),.09,vOn)
        panel(rect(.02,h-.45),'S',(x,-.12,0),.1,ocre)
    for i in range(4): caja(-1.5-.12*i,1.5+.12*i,-.32-.2*(i+1),-.1,0,.2-.05*i,blanco)
    # torres
    for sx in(-1,1):
        x=sx*1.62; a=.52
        caja(x-a,x+a,-.3,.74,0,3.7,crema); caja(x-a-.05,x+a+.05,-.35,.79,0,.3,ocre)
        for z in(1.2,2.45,3.65): caja(x-a-.1,x+a+.1,-.4,.84,z,z+.1,blanco)
        for px in(x-a+.06,x+a-.06):
            for py in(-.3,.74): caja(px-.08,px+.08,py-.05,py+.05,.3,3.65,blanco)
        for z,h in((.45,.6),(1.45,.8),(2.65,.8)):
            for s,o in(('S',(x,-.3,z)),('E',(x+a,.22,z)),('W',(x-a,.22,z))):ventana(s,o,.26,h,vOn if z>1 else vOff,blanco)
        torno(x,.22,[(.56,3.75),(.56,3.85),(.46,3.85),(.46,4.5),(.58,4.5),(.58,4.6)],crema,8,False)
        for k in range(8):
            an=2*math.pi*k/8; elip((x+.43*math.cos(an),.22+.43*math.sin(an),4.15),(.1,.1,.22),vOn)
            an+=math.pi/8; tubo((x+.48*math.cos(an),.22+.48*math.sin(an),3.85),(x+.48*math.cos(an),.22+.48*math.sin(an),4.5),.05,.05,blanco)
        torno(x,.22,[(.56*math.cos(t*math.pi/2/12),4.6+.72*math.sin(t*math.pi/2/12)) for t in range(12)]+[(.05,5.32)],teja,24)
        torno(x,.22,[(.12,5.28),(.12,5.45),(.16,5.45),(.02,5.62)],blanco,10); cruz(x,.22,5.6,.26)
    for x in(-2.3,-1.0,1.0,2.3): foco((x,-1.2,.4),CAL,70)
    for y in(1.5,3.5,5.5): foco((3.0,y,.4),CAL,60)
    foco((1.4,cy-1.4,3.0),CAL,25); foco((-1.2,3.4,3.2),CAL,25)
    # jardin
    G.padre=None
    for i in range(16): arbusto(-4.1+i*.56,-2.2+random.random()*.3,.30+.1*random.random())
    camara(-4.4,5.2,-.45,6.35)
    noche_y_dia('catedral')
def cruz(x,y,z,h):
    caja(x-.03,x+.03,y-.03,y+.03,z,z+h,blanco); caja(x-h*.3,x+h*.3,y-.03,y+.03,z+h*.58,z+h*.58+.05,blanco)

def hojas(nubes,n,m,tam=.07,sem=1):
    """Follaje: miles de hojitas repartidas en esferas."""
    R=random.Random(sem); v=[];f=[]
    tot=sum(r[1]**2 for r in nubes)
    for c,r in nubes:
        for _ in range(int(n*r*r/tot)):
            d=V((R.gauss(0,1),R.gauss(0,1),R.gauss(0,1))).normalized()*r*(R.random()**.35); d.z*=.75
            p=V(c)+d; q=Euler((R.random()*6.3,R.random()*6.3,R.random()*6.3)).to_matrix(); t=tam*(.6+R.random()*.8); k=len(v)
            v+=[p+q@V(a)*t for a in((-1,0,0),(-.2,-.45,.1),(1,0,0),(-.2,.45,.1))]; f.append((k,k+1,k+2,k+3))
    return malla(v,f,m)
def follaje(n,col): return mat(n,col,.55,var=.5,scale=2.5)
def arbusto(x,y,r,flores=False):
    hojas([((x+dx*r,y,r*.7),r) for dx in(-.5,0,.5)],500,follaje('fb',(.05,.17,.03)),.06,int(x*100))
    if flores:
        R=random.Random(int(x*77)); rojo=mat('cayena',(.75,.02,.02),.5); am=mat('polen',(.9,.6,.05))
        for _ in range(5):
            a=R.random()*3.14; c=V((x+r*1.2*math.cos(a),y-r*.9,r*(.5+.9*math.sin(a)*R.random())))
            for k in range(5):
                t=2*math.pi*k/5; elip(c+V((.07*math.cos(t),0,.07*math.sin(t))),(.06,.025,.06),rojo)
            capsula(c,c+V((.01,-.1,.02)),.012,.012,am)

def centro():
    grupo(0,0,0,40); A=3.5; azul=mat('azul',(.02,.09,.28),.4); letra=vidrio('letra',(1,.95,.85),2.2)
    letra.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.8,.8,.75,1)
    # esquina al frente: fachada S (y=0) y fachada W (x=0)
    caja(0,A,0,A,0,5.5,conc2)
    n=7; z0=1.15; H=.6
    for i in range(n):
        z=z0+i*H
        caja(-.16,A+.1,-.16,A+.1,z,z+.24,conc); caja(-.2,A+.1,-.2,A+.1,z+.24,z+.28,blanco)
        for k in range(7):
            u=.25+k*.5
            panel(rect(.42,.31),'S',(u,0,z+.28),.02,azar()); panel(rect(.42,.31),'W',(0,u,z+.28),.02,azar())
            caja(u+.21,u+.27,-.06,.02,z+.2,z+H,conc); caja(-.06,.02,u+.21,u+.27,z+.2,z+H,conc)
        if i%2==0:
            for u in(1.1+i*.2,2.6-i*.1): caja(u,u+.22,-.3,-.1,z+.05,z+.22,metal); caja(-.3,-.1,u,u+.22,z+.05,z+.22,metal)
    zt=z0+n*H; caja(-.18,A+.1,-.18,A+.1,zt,zt+.2,conc); caja(.5,A-.3,.5,A-.3,zt,zt+.5,conc2)
    for u in range(6): panel(rect(.36,.28),'S',(.8+u*.42,.5,zt+.14),.02,azar())
    tubo((2.8,2.6,zt+.5),(2.8,2.6,zt+.62),.4,.4,metal)
    # local comercial
    caja(-.12,A,-.12,A,.72,1.18,azul)
    texto('TEJIDOS LA IGUANA',1.75,-.15,.95,.36,letra); t=texto('TEJIDOS LA IGUANA',-.15,1.75,.95,.36,letra,-90)
    for k in range(6):
        u=.35+k*.56; panel(rect(.48,.6),'S',(u,0,.06),.03,vOn); panel(rect(.48,.6),'W',(0,u,.06),.03,vOn)
    caja(-.7,A,-.7,0,.0,.05,conc); 
    for k in range(4):
        foco((.4+k*.9,-.6,.55),CAL,10); foco((-.6,.4+k*.9,.55),CAL,10); foco((.4+k*.9,-.9,2.6),CAL,16); foco((-.9,.4+k*.9,2.6),CAL,16)
    G.padre=None
    camara(-2.6,2.9,-.75,6.35); noche_y_dia('centro')

def comercios():
    G.padre=None; x=0
    datos=[('PANADERÍA',1.9,2.3,(.62,.20,.14)),('AREPERA EL CATIRE',2.4,1.9,(.16,.36,.40)),('FARMACIA',1.8,2.9,(.62,.56,.40)),('LA BODEGUITA',2.0,2.1,(.70,.42,.10))]
    let=vidrio('let2',(1,.9,.7),2.5); let.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.8,.78,.7,1)
    for i,(t,w,h,c) in enumerate(datos):
        m=mat('loc%d'%i,c,.85,var=.2,estira=(1,1,.3),bump=.15); d=.12*(i%2)
        caja(x,x+w,d,3,0,h,m); caja(x-.04,x+w+.04,d-.1,3,h,h+.14,blanco)
        caja(x+.08,x+w-.08,d-.14,d,.98,1.3,mat('ro%d'%i,[(.30,.04,.03),(.5,.3,.02),(.03,.22,.08),(.04,.07,.25)][i],.4))
        texto(t,x+w/2,d-.17,1.14,.23 if len(t)<13 else .2,let)
        k=int(w/.62)
        for j in range(k):
            u=x+w*(j+.5)/k
            if (i+j)%2:
                panel(rect(w/k-.12,.9),'S',(u,d,.02),.03,vOn)
                panel(rect(.03,.9),'S',(u,d,.02),.06,metal)
            else:
                for q in range(9): tubo((u-w/k/2+.06,d-.02,.06+q*.1),(u+w/k/2-.06,d-.02,.06+q*.1),.05,.05,conc,8)
            if h>2:
                ventana('S',(u,d,1.55),.34,.5,azar(),blanco,False)
                if h>2.6: ventana('S',(u,d,2.25),.34,.5,azar(),blanco,False)
        # toldo
        for q in range(8):
            a=x+.1+(w-.2)*q/8; b=x+.1+(w-.2)*(q+1)/8
            malla([(a,d-.1,.98),(b,d-.1,.98),(b,d-.55,.78),(a,d-.55,.78)],[(0,1,2,3)],mat('td%d'%(q%2*(i+1)),(.75,.72,.66) if q%2==0 else c,.8))
        foco((x+w/2,d-.5,.6),CAL,22); foco((x+w/2,d-.9,1.8),CAL,18)
        tubo((x+w*.7,1.2,h),(x+w*.7,1.2,h+.4),.28,.28,mat('tanque',(.04,.10,.26),.5)); x+=w+.02
    camara(-.15,x+.15,-.1,3.55); noche_y_dia('comercios')

def casas():
    G.padre=None; x=0
    for i,(w,h,c) in enumerate([(1.8,1.45,(.68,.36,.08)),(1.7,1.6,(.10,.36,.42)),(1.9,1.4,(.62,.16,.18)),(1.75,1.65,(.18,.38,.14))]):
        m=mat('casa%d'%i,c,.85,var=.2,estira=(1,1,.3),bump=.2); caja(x,x+w,0,2.4,0,h,m); caja(x,x+w,-.04,.02,0,.28,ocre if i%2 else blanco)
        caja(x,x+w,-.06,.02,h-.12,h,blanco)
        prisma(x-.02,x+w+.02,-.3,2.6,h,h+.75,teja,'x')
        for q in range(int(w/.13)):
            u=x+.06+q*.13; tubo((u,-.32,h+.0),(u,1.15,h+.76),.055,.055,teja,8)
        ventana('S',(x+w*.5,0,.02),.42,.98,madera,blanco)
        for u in(.2,.8):
            X=x+w*u; ventana('S',(X,0,.45),.34,.6,vOn,blanco,False)
            for q in range(5): tubo((X-.16+q*.08,-.12,.45),(X-.16+q*.08,-.12,1.05),.011,.011,metal,6)
        foco((x+w*.5,-.35,1.15),CAL,14); elip((x+w*.5,-.1,1.17),.05,vOn); x+=w+.01
    camara(-.1,x+.1,-.1,2.75); noche_y_dia('casas')

def edificio():
    G.padre=None; m=mat('ed',(.46,.40,.36),.85,var=.2,estira=(1,1,.3)); r=mat('ed2',(.42,.13,.08),.8,var=.2)
    caja(0,3.2,0,2,0,4.7,m); caja(1.25,1.95,-.12,.1,0,5.0,r); caja(-.08,3.28,-.1,2,4.7,4.85,blanco)
    for f in range(7):
        z=.55+f*.6
        for x in(.1,2.05):
            caja(x,x+1.05,-.3,0,z-.06,z,conc)
            for q in range(10): tubo((x+.03+q*.11,-.28,z),(x+.03+q*.11,-.28,z+.2),.012,.012,metal,6)
            caja(x,x+1.05,-.31,-.26,z+.2,z+.23,blanco)
            panel(rect(.5,.42),'S',(x+.34,0,z),.02,azar()); panel(rect(.28,.28),'S',(x+.82,0,z+.12),.02,azar())
        panel(rect(.34,.2),'S',(1.6,-.12,z+.12),.02,vFr)
        if f%2: elip((2.3,-.3,z+.1),(.15,.05,.05),mat('ropa',(.7,.2,.2)))
    panel(arco(.5,.5),'S',(1.6,-.12,0),.03,vOn)
    for z in(.5,2.2,3.8): foco((.6,-.8,z),CAL,16); foco((2.6,-.8,z),CAL,16)
    tubo((2.4,1,4.85),(2.4,1,5.3),.32,.32,mat('tanque',(.04,.10,.26),.5)); tubo((.7,1,4.85),(.7,1,5.6),.015,.015,metal)
    camara(-.15,3.35,-.1,5.65); noche_y_dia('edificio')

def laguna():
    G.padre=None; Y=15; W=14
    agua=mat('agua',(.02,.09,.12),.06,0,bump=.16,bscale=5); 
    malla([(-1,-.5,0),(W+1,-.5,0),(W+1,Y,0),(-1,Y,0)],[(0,1,2,3)],agua)
    cesp=mat('cesped',(.06,.17,.03),.9,var=.4); caja(-1,W+1,Y-.1,Y+8,-.3,.12,cesp)
    # galerias de ladrillo
    for a,b in((.1,5.6),(8.4,13.9)):
        caja(a,b,Y+1,Y+3,.1,1.25,ladr); caja(a-.1,b+.1,Y+.5,Y+3.2,1.25,1.42,mat('tc',(.30,.07,.04),.8,var=.2))
        k=10
        for i in range(k):
            u=a+.3+(b-a-.6)*i/(k-1); caja(u-.06,u+.06,Y+.55,Y+.68,.1,1.25,ladr)
            if i<k-1: panel(rect(.4,.6),'S',(u+.27,Y+1,.45),.02,vOn if i%3 else vFr)
        for i in range(4): foco((a+.8+i*1.3,Y+.4,.9),CAL,22)
    # torres amarillas
    for x in(2.6,11.4):
        caja(x-.45,x+.45,Y+.4,Y+1.3,.1,2.7,amar); caja(x-.52,x+.52,Y+.33,Y+1.37,2.7,2.82,amar); 
        panel(rect(.42,.7),'S',(x-.02,Y+.4,1.75),.02,madera); panel(rect(.1,1.4),'S',(x-.3,Y+.4,.2),.02,mat('am2',(.5,.3,.05)))
        tubo((x,Y+.8,2.8),(x,Y+.8,3.2),.02,.02,metal); foco((x,Y-.3,.5),CAL,60); foco((x-.6,Y-.2,2.3),CAL,14)
    # portico
    caja(5.5,8.5,Y+1.2,Y+3,.1,1.5,conc)
    for i in range(6): tubo((5.9+i*.44,Y+.3,.15),(5.9+i*.44,Y+.3,1.5),.09,.075,blanco); caja(5.8+i*.44,6.0+i*.44,Y+.2,Y+.4,1.45,1.55,blanco)
    caja(5.6,8.4,Y+.1,Y+1.3,1.52,1.75,amar); panel([(-1.5,0),(1.5,0),(0,.62)],'S',(7,Y+.1,1.75),.05,amar); panel([(-1.15,.09),(1.15,.09),(0,.5)],'S',(7,Y+.04,1.75),.02,crema)
    caja(5.5,8.5,Y,Y+1.3,.05,.17,blanco)
    for x in(6.1,7,7.9): foco((x,Y+.7,.5),CAL,25); foco((x,Y-.4,.6),CAL,25)
    for i in range(34):
        x=.1+i*.42
        if not 5.4<x<8.6: arbusto(x,Y-.0+.3*random.random(),.3)
    # palmeras al fondo y nenufares
    for x in(1.2,4.4,9.6,12.8): palma_en(x,Y+.2,1.9+random.random()*.5,int(x*10))
    nm=mat('nen',(.06,.22,.04),.5)
    for i in range(26):
        x,y=random.uniform(.2,W-.2),random.uniform(.2,5); elip((x,y,.015),(.16,.3,.015),nm)
        if i%4==0: elip((x,y,.06),(.05,.05,.05),mat('flor',(.8,.4,.55)))
    camara(0,W,-.1,6.4,150,11); noche_y_dia('laguna',64)

def palma_en(x,y,h,sem=1):
    R=random.Random(sem); tr=mat('tronco',(.25,.17,.11),.9,var=.4,scale=10); P=[V((x+.25*(t/10)**2*h*.4,y,h*t/10)) for t in range(11)]
    for i in range(10): tubo(P[i],P[i+1]+V((0,0,.02)),.09-.003*i,.10-.004*i,tr,12)
    c=P[-1]; v=[];f=[]
    for k in range(15):
        a=2*math.pi*k/15+R.random()*.3; el=R.uniform(-.1,1.0); L=h*.42*R.uniform(.85,1.1)
        pr=c.copy()
        for s in range(16):
            t=(s+1)/16; ang=el-1.9*t*t
            q=pr+V((math.cos(a)*math.cos(ang),math.sin(a)*math.cos(ang),math.sin(ang)))*L/16
            lado=V((-math.sin(a),math.cos(a),0)); largo=L*.30*math.sin(math.pi*min(1,.12+t*.9))
            for sg in(-1,1):
                b=len(v); pt=q+lado*sg*largo+V((math.cos(a),math.sin(a),0))*largo*.5+V((0,0,-largo*.45))
                v+=[pr,q,pt]; f.append((b,b+1,b+2))
            pr=q
    malla(v,f,follaje('fp',(.06,.20,.04)))
    for k in range(5): elip(c+V((.1*math.cos(k*1.3),.1*math.sin(k*1.3)-.03,-.1)),.075,mat('coco',(.14,.10,.02),.5))

if __name__=='__main__':
    for n in elegidos():
        random.seed(7); nueva(); mats(); globals()[n]()
