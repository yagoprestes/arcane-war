#!/usr/bin/env python3
"""Gera os sprites pixel art originais do Arcane War (sem assets de terceiros).
Uso: python3 tools/generate_sprites.py  (requer Pillow: pip install pillow)
"""
from PIL import Image, ImageDraw
import os, math, random
random.seed(7)
ROOT = os.path.join(os.path.dirname(__file__), "..")
SP = os.path.join(ROOT, "assets", "sprites")
BG = os.path.join(ROOT, "assets", "backgrounds")
os.makedirs(SP, exist_ok=True); os.makedirs(BG, exist_ok=True)

def save(img, path, scale=4):
    img.resize((img.width*scale, img.height*scale), Image.NEAREST).save(path)
    print("gerado", path)

def canvas(w,h): return Image.new("RGBA",(w,h),(0,0,0,0))
def R(d,x,y,w,h,c): d.rectangle([x,y,x+w-1,y+h-1],fill=c)
def P(d,x,y,c): d.point((x,y),fill=c)

# ---------- MAGO (48x56) ----------
def mage(frame):
    im=canvas(48,56); d=ImageDraw.Draw(im)
    OUT=(24,16,38,255); SKIN=(242,196,154,255); SKIN2=(214,158,110,255)
    HAIR=(74,44,28,255); HAT=(52,38,110,255); HAT2=(38,26,84,255); GOLD=(240,192,64,255)
    CAPE=(128,28,52,255); CAPE2=(92,18,40,255); ARM=(96,108,140,255); ARM2=(64,74,104,255)
    TUNIC=(44,84,120,255); BOOT=(52,36,28,255); GLOW=(120,230,255,255)
    sway = [0,2,-2,1,0][frame]
    # capa fluida atras
    for i in range(30):
        w = 6 + int(7*math.sin(i/30*math.pi)) + (sway if i>18 else 0)
        R(d, 10-w//2, 16+i, w, 1, CAPE if i%5 else CAPE2)
    R(d,4,42,5,8,CAPE2); R(d,3,48,4,5,CAPE2)
    # pernas (frames de corrida/pulo)
    if frame==1: legs=[(17,40,4,11),(27,38,7,5),(31,42,4,9)]
    elif frame==2: legs=[(24,40,4,11),(15,38,7,5),(13,42,4,9)]
    elif frame==3: legs=[(17,39,4,8),(26,39,4,7)]
    else: legs=[(18,40,4,11),(26,40,4,11)]
    for x,y,w,h in legs: R(d,x,y,w,h,(40,44,72,255))
    R(d,legs[0][0]-1,50 if frame!=3 else 46,7,3,BOOT); R(d,legs[-1][0]-1,50 if frame!=3 else 45,7,3,BOOT)
    # torso: tunica + armadura com detalhes
    R(d,16,22,16,19,TUNIC); R(d,16,22,16,3,ARM); R(d,18,25,12,10,ARM)
    R(d,18,25,12,2,(150,164,196,255)); R(d,23,27,2,7,ARM2)
    R(d,20,29,3,3,GOLD); R(d,26,29,3,3,GOLD)  # medalhas
    R(d,16,37,16,3,(70,48,30,255)); R(d,22,37,4,3,GOLD)  # cinto/fivela
    R(d,17,40,14,2,(34,64,96,255))
    # ombreiras
    R(d,13,21,6,6,ARM); R(d,13,21,6,2,(170,184,214,255))
    R(d,29,21,6,6,ARM); R(d,29,21,6,2,(170,184,214,255))
    # braco esquerdo com livro
    R(d,12,27,4,9,TUNIC); R(d,10,35,4,4,SKIN)
    R(d,6,32,7,9,(110,36,44,255)); R(d,7,33,5,7,(238,226,196,255)); R(d,8,35,3,1,(120,110,90,255)); R(d,8,37,3,1,(120,110,90,255))
    # braco direito + varinha (frame 4 = atirando)
    if frame==4:
        R(d,32,24,8,4,TUNIC); R(d,39,24,4,4,SKIN)
        for i in range(9): P(d,42+i,23-i//3,(120,80,44,255)); P(d,42+i,24-i//3,(90,58,30,255))
        R(d,45,18,3,3,GLOW); P(d,46,16,GLOW); P(d,44,20,GLOW); P(d,48,21,GLOW)
    else:
        R(d,32,27,4,9,TUNIC); R(d,33,35,4,4,SKIN)
        for i in range(8): P(d,36+i,34-i,(120,80,44,255))
        R(d,43,25,3,3,GLOW)
    # cabeca: rosto jovem, nariz curto (nada de Pinoquio!)
    R(d,18,10,12,12,SKIN); R(d,18,20,12,2,SKIN2)
    R(d,17,12,3,9,HAIR); R(d,28,12,3,8,HAIR)      # cabelo lateral
    R(d,20,14,2,4,(255,255,255,255)); R(d,26,14,2,4,(255,255,255,255))
    R(d,20,15,2,3,(30,24,40,255)); R(d,26,15,2,3,(30,24,40,255))  # olhos
    P(d,21,15,(140,220,255,255)); P(d,27,15,(140,220,255,255))
    R(d,19,13,4,1,HAIR); R(d,25,13,4,1,HAIR)      # sobrancelhas
    P(d,24,18,SKIN2)                               # nariz curto
    R(d,22,20,4,1,(150,84,70,255))                 # boca
    P(d,19,18,(240,150,130,255)); P(d,28,18,(240,150,130,255))  # bochechas
    # chapeu de mago pontudo com faixa dourada e estrela
    R(d,14,9,20,3,HAT2); R(d,15,8,18,2,HAT)
    for i in range(9):
        w=14-i; R(d,17+i//2,7-i,w,1,HAT if i%2 else HAT2)
    R(d,22,0,3,3,HAT); P(d,26,1,HAT2)
    R(d,17,7,14,2,GOLD); P(d,24,7,(255,240,170,255))
    # contorno suave
    px=im.load()
    for y in range(56):
        for x in range(48):
            if px[x,y][3]==0:
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    nx,ny=x+dx,y+dy
                    if 0<=nx<48 and 0<=ny<56 and px[nx,ny][3]>0 and px[nx,ny]!=OUT:
                        px[x,y]=OUT; break
    return im

for i,name in enumerate(["mage_idle","mage_run1","mage_run2","mage_jump","mage_shoot"]):
    save(mage(i), os.path.join(SP,name+".png"))

# ---------- ARANHA ----------
def spider(big=False):
    s=2 if big else 1; W,H=44*s,30*s; im=canvas(W,H); d=ImageDraw.Draw(im)
    BODY=(58,40,84,255); BODY2=(40,28,62,255); MARK=(200,40,60,255); EYE=(255,70,70,255); LEG=(34,24,50,255)
    for side in (-1,1):
        for i in range(4):
            x0=W//2+side*6*s; y0=12*s+i*3*s
            for t in range(16*s):
                x=x0+side*t; y=y0-int(6*s*math.sin(t/(16*s)*math.pi))+ (t//(4*s))
                R(d,x,y,2*s,2*s,LEG)
    d.ellipse([8*s,6*s,36*s,26*s],fill=BODY)
    d.ellipse([12*s,4*s,32*s,18*s],fill=BODY2)
    R(d,20*s,8*s,4*s,10*s,MARK); R(d,17*s,11*s,10*s,3*s,MARK)  # marca vermelha
    for ex in (16,20,25,29): R(d,ex*s,15*s,2*s,2*s,EYE)
    R(d,18*s,21*s,2*s,4*s,(240,240,230,255)); R(d,25*s,21*s,2*s,4*s,(240,240,230,255))  # presas
    if big:
        for i in range(5): R(d,(14+i*4)*s,2*s,2*s,5*s,(120,90,160,255))  # espinhos
    return im
save(spider(), os.path.join(SP,"spider.png"))
save(spider(True), os.path.join(SP,"boss_spider.png"), scale=3)

# ---------- FANTASMA ----------
def ghost():
    im=canvas(36,44); d=ImageDraw.Draw(im)
    C=(214,232,255,235); C2=(160,196,240,235); DARK=(30,40,80,255)
    d.ellipse([4,2,32,26],fill=C); R(d,4,14,28,20,C)
    for i in range(4): d.polygon([(4+i*7,34),(11+i*7,34),(7+i*7,43)],fill=C2)
    R(d,6,6,6,14,(255,255,255,200))
    d.ellipse([11,14,16,21],fill=DARK); d.ellipse([21,14,26,21],fill=DARK)
    P(d,13,16,(255,255,255,255)); P(d,23,16,(255,255,255,255))
    d.ellipse([15,24,21,31],fill=DARK)
    R(d,2,22,5,3,C2); R(d,29,22,5,3,C2)
    return im
save(ghost(), os.path.join(SP,"ghost.png"))

# ---------- MORCEGO ----------
def bat(frame):
    im=canvas(40,24); d=ImageDraw.Draw(im); C=(70,52,110,255); C2=(46,34,78,255); EYE=(255,210,80,255)
    up = frame==0
    for side in (-1,1):
        for t in range(15):
            x=20+side*(4+t); y=10-(t//2 if up else -t//3)
            R(d,x,y,2,3,C if t%3 else C2)
    d.ellipse([15,6,25,18],fill=C); R(d,16,3,3,5,C2); R(d,21,3,3,5,C2)
    R(d,17,10,2,2,EYE); R(d,21,10,2,2,EYE)
    P(d,18,15,(255,255,255,255)); P(d,22,15,(255,255,255,255))
    return im
save(bat(0), os.path.join(SP,"bat1.png")); save(bat(1), os.path.join(SP,"bat2.png"))

# ---------- CAVALEIRO COM ESCUDO ----------
def knight():
    im=canvas(44,56); d=ImageDraw.Draw(im)
    ARM=(128,138,164,255); ARM2=(88,98,128,255); DARK=(40,44,64,255); RED=(170,36,52,255); GOLD=(240,192,64,255)
    R(d,16,40,5,11,DARK); R(d,25,40,5,11,DARK); R(d,14,50,8,3,(30,30,40,255)); R(d,24,50,8,3,(30,30,40,255))
    R(d,14,22,18,19,ARM2); R(d,16,24,14,12,ARM); R(d,21,26,4,8,RED)
    R(d,17,10,12,12,ARM); R(d,17,10,12,3,(180,192,218,255))
    R(d,18,15,10,2,DARK); P(d,20,15,(255,80,80,255)); P(d,25,15,(255,80,80,255))  # olhos vermelhos
    for i in range(6): R(d,22,4+i,3,1,RED)  # pluma
    R(d,20,2,6,3,RED)
    # escudo grande na frente
    d.polygon([(30,20),(43,20),(43,38),(36,48),(30,38)],fill=ARM)
    d.polygon([(32,22),(41,22),(41,37),(36,44),(32,37)],fill=ARM2)
    R(d,35,26,3,12,GOLD); R(d,33,29,7,3,GOLD)
    R(d,8,26,5,12,ARM2)  # braco espada
    for i in range(10): P(d,10-i//3,25-i,(210,220,240,255))
    return im
save(knight(), os.path.join(SP,"knight.png"))

# ---------- VASSOURA (legado) ----------
# Desde a v4.2.0 a vassoura e desenhada em codigo (_draw_vassoura em
# scripts/main.gd); este sprite simples nao e mais usado pelo jogo.
def broom():
    im=canvas(52,20); d=ImageDraw.Draw(im)
    for i in range(30): R(d,18+i,9-(i//10),2,2,(128,86,44,255))
    for i in range(14):
        R(d,2+i,4+i//2,3,2,(196,156,72,255)); R(d,2+i,14-i//2,3,2,(170,128,52,255))
    R(d,15,6,4,9,(110,36,44,255)); R(d,15,8,4,2,(240,192,64,255))
    return im
save(broom(), os.path.join(SP,"broom.png"))

# ---------- FUNDO: ceu + lua + castelo (parallax longe) ----------
def bg_far():
    W,H=576,324; im=Image.new("RGBA",(W,H),(16,18,48,255)); d=ImageDraw.Draw(im)
    for y in range(H):
        t=y/H; d.line([(0,y),(W,y)],fill=(int(14+30*t),int(16+22*t),int(48+40*(1-t)),255))
    for _ in range(220):
        x,y=random.randrange(W),random.randrange(190); c=random.choice([(255,255,255,255),(200,220,255,255),(255,240,200,255)])
        P(d,x,y,c)
        if random.random()<0.12: P(d,x+1,y,c); P(d,x,y+1,c)
    # lua cheia
    d.ellipse([430,26,510,106],fill=(246,238,210,255))
    d.ellipse([448,44,466,62],fill=(226,214,182,255)); d.ellipse([478,70,492,84],fill=(226,214,182,255))
    d.ellipse([462,84,472,94],fill=(232,220,190,255))
    # castelo gotico silhueta com janelas acesas
    C=(24,22,52,255); C2=(32,30,66,255)
    R(d,60,170,190,154,C); R(d,40,120,44,204,C); R(d,226,100,50,224,C); R(d,120,80,56,244,C2)
    for x,y,w in [(36,120,52),(222,100,58),(114,80,68)]:
        d.polygon([(x,y),(x+w,y),(x+w//2,y-52)],fill=(18,16,44,255))
        R(d,x+w//2-1,y-66,2,16,C); d.polygon([(x+w//2+1,y-66),(x+w//2+16,y-61),(x+w//2+1,y-56)],fill=(170,36,52,255))
    for _ in range(46):
        x=random.randrange(48,268); y=random.randrange(120,300)
        R(d,x,y,4,6,random.choice([(255,196,92,255),(255,220,140,255)]))
    # montanhas
    d.polygon([(0,324),(90,220),(190,324)],fill=(20,26,58,255))
    d.polygon([(300,324),(430,205),(576,324)],fill=(18,24,54,255))
    im.resize((W*2,H*2),Image.NEAREST).save(os.path.join(BG,"bg_far.png")); print("gerado bg_far")

def bg_near():
    W,H=576,324; im=canvas(W,H); d=ImageDraw.Draw(im)
    C=(12,20,34,255)
    for x in range(0,W,36):
        h=90+((x*37)%70)
        R(d,x+14,H-h,7,h,C)
        for i in range(5):
            w=34-i*6; d.polygon([(x+17-w//2,H-h+i*22),(x+17+w//2,H-h+i*22),(x+17,H-h-34+i*22)],fill=C)
    im.resize((W*2,H*2),Image.NEAREST).save(os.path.join(BG,"bg_near.png")); print("gerado bg_near")
bg_far(); bg_near()

# ---------- CHAO / PLATAFORMA ----------
def ground():
    im=canvas(64,64); d=ImageDraw.Draw(im)
    R(d,0,0,64,64,(62,50,74,255))
    for y in range(0,64,16):
        for x in range(0,64,16):
            R(d,x+1,y+1,14,14,(76,62,90,255) if (x+y)%32 else (68,54,82,255))
            P(d,x+4,y+5,(96,82,112,255)); P(d,x+10,y+11,(50,40,62,255))
    R(d,0,0,64,7,(52,96,66,255)); R(d,0,0,64,3,(76,140,88,255))
    for x in range(2,64,7): R(d,x,0,2,4,(92,168,104,255))
    save(im, os.path.join(SP,"ground.png"), scale=2)
def platform():
    im=canvas(64,18); d=ImageDraw.Draw(im)
    R(d,0,4,64,12,(96,72,48,255)); R(d,0,4,64,3,(140,108,66,255))
    for x in range(0,64,16): R(d,x,4,2,12,(70,50,32,255))
    R(d,0,0,64,5,(60,110,70,255))
    save(im, os.path.join(SP,"platform.png"), scale=2)
ground(); platform()

# ---------- CHEFOES PROPRIOS POR MISSAO ----------
def outline(im, col=(18,14,32,255)):
    px=im.load(); W,H=im.size; add=[]
    for y in range(H):
        for x in range(W):
            if px[x,y][3]==0:
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    nx,ny=x+dx,y+dy
                    if 0<=nx<W and 0<=ny<H and px[nx,ny][3]>0:
                        add.append((x,y)); break
    for x,y in add: px[x,y]=col
    return im

def boss_serpent():
    # Serpente do Gelo: corpo enrolado, pescoco erguido, chifres de gelo
    im=canvas(96,72); d=ImageDraw.Draw(im)
    ICE=(120,200,240,255); ICE2=(70,150,215,255); ICE3=(190,235,255,255); DEEP=(36,92,160,255)
    # cauda enrolada (aneis)
    d.ellipse([8,50,88,70],fill=ICE2); d.ellipse([16,46,80,66],fill=ICE)
    d.ellipse([26,50,70,64],fill=ICE2)
    for x in range(14,84,10): R(d,x,58,3,8,DEEP)  # escamas da base
    # corpo subindo em S
    for i in range(34):
        t=i/34; x=58-int(26*math.sin(t*2.4)); y=54-i
        w=17-int(6*t)
        R(d,x-w//2,y,w,2,ICE if i%4 else ICE2)
        R(d,x-w//2,y,4,2,ICE3)                     # brilho lateral
        if i%6==3: d.polygon([(x+w//2,y),(x+w//2+7,y-5),(x+w//2,y+3)],fill=ICE3)  # espinho
    # cabeca
    hx,hy=30,8
    d.ellipse([hx-4,hy,hx+24,hy+16],fill=ICE)
    d.polygon([(hx+16,hy+6),(hx+34,hy+10),(hx+16,hy+14)],fill=ICE2)  # focinho
    R(d,hx+26,hy+13,3,6,(255,255,255,255)); R(d,hx+19,hy+13,3,5,(255,255,255,255))  # presas
    d.polygon([(hx,hy+2),(hx-8,hy-6),(hx+5,hy-2)],fill=ICE3)         # chifre
    d.polygon([(hx+9,hy),(hx+4,hy-8),(hx+14,hy-3)],fill=ICE3)
    R(d,hx+8,hy+5,4,4,(20,60,120,255)); P(d,hx+9,hy+5,(160,240,255,255))  # olho
    R(d,hx+6,hy+3,7,2,DEEP)                                            # sobrancelha
    for i in range(6): P(d,hx+34+i,hy+11,(240,120,150,255))            # lingua
    P(d,hx+40,hy+9,(240,120,150,255)); P(d,hx+40,hy+13,(240,120,150,255))
    return outline(im)
save(boss_serpent(), os.path.join(SP,"boss_serpent.png"), scale=4)

def boss_nyxaroth():
    # Entidade ancestral: asas, chifres, nucleo vermelho, garras
    im=canvas(96,80); d=ImageDraw.Draw(im)
    DARK=(34,24,58,255); DARK2=(22,16,42,255); WING=(58,36,96,255); RED=(255,60,70,255); GOLD=(240,192,64,255)
    for side in (-1,1):  # asas membranosas
        cx=48+side*10
        for t in range(34):
            x=cx+side*t; y=16+int(14*math.sin(t/34*math.pi))
            R(d,x,y,2,20-int(t*0.45),WING if t%4 else DARK)
        d.polygon([(cx,14),(cx+side*36,4),(cx+side*30,20)],fill=WING)
    # manto/tentaculos
    for i in range(38):
        w=26-int(10*math.sin(i/38*math.pi))
        R(d,48-w//2,34+i,w,1,DARK if i%5 else DARK2)
    for k in range(5):
        x=34+k*7
        for i in range(9): R(d,x+int(3*math.sin(i/2+k)),70+i,3,1,DARK2)
    # torso e nucleo
    R(d,36,24,24,20,DARK); R(d,36,24,24,4,WING)
    d.ellipse([42,30,54,44],fill=RED); d.ellipse([45,33,51,41],fill=(255,180,120,255))
    # bracos com garras
    for side in (-1,1):
        for t in range(16): R(d,48+side*(12+t),28+t//2,3,3,DARK)
        for c in range(3): R(d,48+side*28,36+c*3,side*6 if side>0 else 6,2,(220,224,240,255)) if side>0 else R(d,48+side*28-6,36+c*3,6,2,(220,224,240,255))
    # cabeca com chifres e coroa quebrada
    d.ellipse([39,6,57,24],fill=DARK2)
    for side in (-1,1):
        d.polygon([(48+side*7,8),(48+side*20,-2),(48+side*12,12)],fill=(90,70,130,255))
    R(d,42,13,4,3,RED); R(d,50,13,4,3,RED)
    R(d,44,20,8,2,(10,8,20,255))
    for x in (44,47,50): R(d,x,20,2,3,(240,240,230,255))
    R(d,43,4,10,3,GOLD); R(d,44,1,2,3,GOLD); R(d,50,1,2,3,GOLD)
    return outline(im)
save(boss_nyxaroth(), os.path.join(SP,"boss_nyxaroth.png"), scale=4)

def boss_knight():
    # Cavaleiro das Trevas gigante: armadura negra, capa, espadao e escudo
    im=canvas(80,84); d=ImageDraw.Draw(im)
    ARM=(70,76,104,255); ARM2=(44,48,72,255); DARK=(26,28,44,255); RED=(190,36,54,255); GOLD=(240,192,64,255)
    for i in range(52): R(d,14-int(6*math.sin(i/52*math.pi)),20+i,10,1,(110,22,40,255) if i%6 else (84,16,32,255))  # capa
    R(d,30,58,7,20,DARK); R(d,44,58,7,20,DARK); R(d,27,77,11,4,(16,16,26,255)); R(d,43,77,11,4,(16,16,26,255))
    R(d,26,30,28,30,ARM2); R(d,29,33,22,20,ARM); R(d,38,36,4,14,RED); R(d,34,40,12,4,RED)
    R(d,26,56,28,4,(52,38,26,255)); R(d,37,56,6,4,GOLD)
    R(d,22,28,10,10,ARM); R(d,48,28,10,10,ARM)  # ombreiras
    R(d,31,12,18,18,ARM); R(d,31,12,18,4,(150,162,196,255))
    R(d,33,19,14,3,DARK); R(d,35,20,3,2,RED); R(d,43,20,3,2,RED)
    for i in range(9): R(d,38,3+i,4,1,RED)  # pluma
    R(d,35,0,10,4,RED)
    d.polygon([(54,32),(74,32),(74,58),(64,72),(54,58)],fill=ARM)  # escudo
    d.polygon([(57,35),(71,35),(71,57),(64,67),(57,57)],fill=ARM2)
    R(d,62,40,4,16,GOLD); R(d,58,45,12,4,GOLD)
    for i in range(26): R(d,24-i//2,34-i,3,2,(215,226,248,255))  # espadao
    R(d,18,36,10,3,GOLD)
    return outline(im)
save(boss_knight(), os.path.join(SP,"boss_knight.png"), scale=4)

def boss_guardian():
    # Guardiao da Academia: gargula de pedra com asas
    im=canvas(92,76); d=ImageDraw.Draw(im)
    ST=(118,126,148,255); ST2=(84,92,116,255); ST3=(156,166,190,255); EYE=(120,230,255,255)
    for side in (-1,1):
        cx=46+side*12
        for t in range(30):
            x=cx+side*t; y=14+int(12*math.sin(t/30*math.pi))
            R(d,x,y,2,18-int(t*0.4),ST2 if t%4 else ST)
    R(d,32,30,28,28,ST2); R(d,35,33,22,18,ST); R(d,43,36,6,12,ST3)
    R(d,34,56,8,14,ST2); R(d,50,56,8,14,ST2)
    for x in (32,38,50,56): R(d,x,69,4,4,(230,234,244,255))  # garras pes
    for side in (-1,1):
        for t in range(14): R(d,46+side*(14+t),36+t//2,4,4,ST2)
        for c in range(3):
            gx=46+side*28
            R(d,gx if side>0 else gx-6,42+c*4,6,2,(230,234,244,255))
    d.ellipse([36,8,56,28],fill=ST); R(d,38,10,16,4,ST3)
    for side in (-1,1): d.polygon([(46+side*8,10),(46+side*18,0),(46+side*13,14)],fill=ST3)
    R(d,40,17,4,3,EYE); R(d,49,17,4,3,EYE); R(d,39,15,6,2,ST2); R(d,48,15,6,2,ST2)
    R(d,42,24,9,3,(40,44,62,255))
    for x in (43,46,49): R(d,x,24,2,4,(240,244,250,255))
    R(d,44,28,5,5,(90,200,255,255))  # cristal no peito
    return outline(im)
save(boss_guardian(), os.path.join(SP,"boss_guardian.png"), scale=4)

def boss_sorcerer():
    # Feiticeiro das Trevas: capuz, barba, cajado com orbe roxo
    im=canvas(76,84); d=ImageDraw.Draw(im)
    ROBE=(66,36,110,255); ROBE2=(44,24,78,255); SKIN=(226,186,150,255); ORB=(196,110,255,255); GOLD=(240,192,64,255)
    for i in range(56):
        w=22+int(14*i/56)
        R(d,34-w//2,26+i,w,1,ROBE if i%6 else ROBE2)
    R(d,20,78,30,4,ROBE2)
    R(d,26,44,18,4,GOLD)
    d.ellipse([25,6,45,26],fill=ROBE2)          # capuz
    d.ellipse([28,10,42,24],fill=SKIN)
    R(d,30,15,3,3,(30,20,40,255)); R(d,37,15,3,3,(30,20,40,255))
    R(d,29,13,5,2,(200,200,210,255)); R(d,36,13,5,2,(200,200,210,255))
    for i in range(14): R(d,31+i//4,22+i,8-i//3,1,(205,208,220,255))  # barba
    d.polygon([(28,8),(20,-2),(36,4)],fill=ROBE)
    for t in range(58): R(d,58,14+t,3,2,(110,76,44,255))  # cajado
    d.ellipse([50,0,68,18],fill=ORB); d.ellipse([55,3,63,11],fill=(240,210,255,255))
    R(d,48,34,12,5,ROBE); R(d,56,36,5,5,SKIN)   # braco no cajado
    R(d,16,36,8,16,ROBE2); R(d,15,50,5,5,SKIN)
    P(d,30,34,ORB); P(d,40,52,ORB); P(d,28,64,GOLD)
    return outline(im)
save(boss_sorcerer(), os.path.join(SP,"boss_sorcerer.png"), scale=4)
print("OK - sprites gerados em", SP)
