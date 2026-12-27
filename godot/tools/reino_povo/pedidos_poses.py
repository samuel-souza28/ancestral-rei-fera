import cv2,numpy as np,html,base64
P='/home/claude/envio/poses/';V='tools/reino_povo/vistas/';mg=(255,0,255)
a=cv2.imread(V+'bia.jpg');b=cv2.imread(V+'bia_ne.jpg');h0=1080;o=np.full((1536,2752,3),mg,np.uint8)
def fig(i,x0,x1):
    c=i[:,x0:x1];m=((np.minimum(c[...,2].astype(int),c[...,0])-c[...,1])<130).astype(np.uint8);y,x=np.where(m);return c[max(0,y.min()-6):y.max()+7,max(0,x.min()-6):x.max()+7]
F=[fig(a,20,640),fig(a,700,1260),fig(a,1350,1850),fig(b,480,860),fig(a,1940,2560)]
for k,f in enumerate(F):
    s=h0/f.shape[0];f=cv2.resize(f,None,fx=s,fy=s,interpolation=cv2.INTER_AREA if s<1 else cv2.INTER_LANCZOS4);x=int((k+.5)*550.4-f.shape[1]/2);x=max(2,min(x,2752-f.shape[1]-2));o[228:228+f.shape[0],x:x+f.shape[1]]=f
x=o.astype(int);o[(x[...,2]>225)&(x[...,0]>225)&(x[...,1]<45)]=mg;cv2.imwrite(P+'bia-parada.png',o)
U='''Two images are attached.

IMAGE 1 is the CHARACTER of my 2D game, standing, seen from five directions. IMAGE 2 is the hero of the same game in one frame of the %s animation, seen from the same five directions. Use IMAGE 2 ONLY for the pose.

Redraw the character of IMAGE 1 in the pose of IMAGE 2. This is one frame of an animation, so the person must be exactly the same as in IMAGE 1: same face, same hair, same clothes, same colors, same proportions, same size, same line and same shading.

=== POSE ===
%s
=== END OF POSE ===

THE FIVE VIEWS, side by side in one row, in the same order and at the same place as IMAGE 1: 1) front, 2) three quarter front turned to the right, 3) side view facing right, 4) three quarter back turned to the right, 5) back. All five are in the same moment of the movement. Copy the legs, feet, arms and hands of the hero in each view, one by one.

VERY IMPORTANT:
- "Right" and "left" mean the character's own right and left side.
- The knee bends only forward and the elbow bends only forward. Complete hands with five fingers, complete feet, nothing cut.
- The head stays upright and looks ahead, with the same expression as in IMAGE 1.
- Details that are only on one side (bag, bandage, flower, feather, tail, sword sheath) stay on the same side as in IMAGE 1.
- Hair and clothes follow the movement softly. With a long dress or robe, the fabric opens with the step and only the shoes and what is below the hem appear.
- Hands are empty. Do not copy the hero's body, face, hair, clothes, armor, gloves or boots.
- Heads at the same height and the same size in all five views, the same as in IMAGE 1.

BACKGROUND: flat solid pure magenta (#FF00FF) everywhere. No floor, no shadow on the ground, no motion lines, no dust, no text. Whole body visible, with empty space between the views; they never touch each other.

Wide 16:9 image, maximum resolution (4K).'''
W=[('Andar 1','Pé direito na frente','Walking, contact step. The RIGHT leg is stretched forward and the heel of the right foot touches the ground, toes slightly up. The LEFT leg is stretched back, on the tip of the left foot. The LEFT arm swings forward and the RIGHT arm swings back, both relaxed.'),
('Andar 2','Perna esquerda passando','Walking, passing step. The whole weight is on the RIGHT leg, straight, with the right foot flat on the ground. The LEFT leg is passing beside it: the left knee is bent and pointing forward, the left foot is off the ground. Both arms are close to the body, almost hanging down.'),
('Andar 3','Pé esquerdo na frente','Walking, contact step. The LEFT leg is stretched forward and the heel of the left foot touches the ground, toes slightly up. The RIGHT leg is stretched back, on the tip of the right foot. The RIGHT arm swings forward and the LEFT arm swings back, both relaxed.'),
('Andar 4','Perna direita passando','Walking, passing step. The whole weight is on the LEFT leg, straight, with the left foot flat on the ground. The RIGHT leg is passing beside it: the right knee is bent and pointing forward, the right foot is off the ground. Both arms are close to the body, almost hanging down.')]
R=[('Correr 1','Perna direita na frente, no ar','Running, long stride. The RIGHT leg reaches far forward and the LEFT leg is stretched far back with the knee a little bent, showing the sole from the back. Both feet are off the ground. The body leans a little forward. The LEFT arm is forward and the RIGHT arm is back, elbows bent at ninety degrees, hands closed.'),
('Correr 2','Apoio no pé direito','Running, support step. The weight is on the RIGHT leg, a little bent, right foot flat on the ground. The LEFT leg is folded behind, with the left foot lifted high, showing the sole from the back. Both elbows are bent, hands closed near the waist. The body leans a little forward.'),
('Correr 3','Perna esquerda na frente, no ar','Running, long stride. The LEFT leg reaches far forward and the RIGHT leg is stretched far back with the knee a little bent, showing the sole from the back. Both feet are off the ground. The body leans a little forward. The RIGHT arm is forward and the LEFT arm is back, elbows bent at ninety degrees, hands closed.'),
('Correr 4','Apoio no pé esquerdo','Running, support step. The weight is on the LEFT leg, a little bent, left foot flat on the ground. The RIGHT leg is folded behind, with the right foot lifted high, showing the sole from the back. Both elbows are bent, hands closed near the waist. The body leans a little forward.')]
s=open('/home/claude/envio/npcs/index.html').read();cab=s[:s.index('<header')].replace('Donos das oficinas','Poses dos cidadãos');js=s[s.index('<script>'):];n=[0]
def it(m,k,t,d,p):
    n[0]+=1;i=cv2.imread(P+f'jin-{m}-{k}.png')[250:1300];g=base64.b64encode(cv2.imencode('.jpg',cv2.resize(i,(900,343),interpolation=3),[1,84])[1]).decode()
    return f'<article class="item" id="p{n[0]}"><h2>{t}</h2><p>{d}. Segunda imagem: <b>jin-{m}-{k}.png</b>.</p><img alt="Jin: {d}" style="display:block;width:100%;height:auto;border-radius:6px" src="data:image/jpeg;base64,{g}"><div style="margin-top:12px"><button type="button">Copiar pedido</button></div><details><summary>Ver o texto</summary><pre>{html.escape(U%("walking" if m=="andar" else "running",p))}</pre></details></article>'
open(P+'index.html','w').write(cab+f'''<header class="band topo"><div class="in"><h1>Poses dos cidadãos</h1><p>Quatro poses para andar, para todos. Mais quatro para correr, só para as crianças. Os pedidos servem para qualquer personagem.</p></div></header>
<section class="band passos"><div class="in"><h2>Como gerar</h2><ol><li>Abra uma conversa no Gemini para cada personagem.</li><li>Anexe duas imagens, nesta ordem: o <b>personagem parado</b>, a folha de cinco vistas que você já gerou, e a <b>pose do Jin</b>.</li><li>Copie o pedido da pose e gere na maior qualidade.</li><li>Para a próxima pose, anexe de novo as duas imagens. Use sempre a folha parada original, não a última que saiu.</li><li>Mande as quatro imagens aqui, na ordem.</li></ol></div></section>
<main class="band"><div class="in"><h2 style="margin:28px 0 4px">Andar</h2>{''.join(it('andar',k,*w) for k,w in enumerate(W,1))}<h2 style="margin:28px 0 4px">Correr (crianças)</h2>{''.join(it('correr',k,*w) for k,w in enumerate(R,1))}</div></main>
'''+js);print(n[0],len(U%('walking',W[0][2])))
