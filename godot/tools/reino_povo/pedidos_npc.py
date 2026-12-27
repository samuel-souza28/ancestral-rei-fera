import sys,cv2,html,base64,numpy as np
sys.path.insert(0,'/tmp/mz');import pcri
o=cv2.imread('/tmp/mz/jin5x4.png');m=np.full((1536,2752,3),(255,0,255),np.uint8);k=1.22
for d in range(5):
    c=o[:1000,d*1024+290:d*1024+730];h=cv2.resize(c,None,fx=k,fy=k,interpolation=cv2.INTER_CUBIC);x=int((d+.5)*550.4-h.shape[1]/2);m[158:158+h.shape[0],x:x+h.shape[1]]=h
x=m.astype(int);m[(x[...,2]>215)&(x[...,0]>215)&(x[...,1]<60)]=(255,0,255);cv2.imwrite('/home/claude/envio/duplas/jin-referencia.png',m)
U='''The attached image is the hero of my 2D game, shown standing in five directions. Use it as the ONLY reference for the art style, the body construction and the five directions.

Create ONE image with a NEW character of the same game, a citizen of the city. The character must look like it was drawn by the same artist, for the same game.

=== CHARACTER ===
%s
=== END OF CHARACTER ===

THE FIVE VIEWS, side by side in one row, from left to right, exactly the same directions as the hero:
1) front
2) three quarter front, turned to the right
3) side view, facing right
4) three quarter back, turned to the right: we see the back and only a little of the right cheek
5) back

BODY: follow the age, size and body type written above. A child is a real child, with a bigger head, round cheeks, short arms and legs and narrow shoulders. An adult keeps the stylized proportions of the hero. An old person shows wrinkles and a softer posture. In the picture the character is drawn large, filling most of the height; the size above is for the proportions.

POSE: standing still and relaxed, feet flat on the ground, slightly apart. Arms hanging down, a little away from the body, with a clear space between arms and clothes. Hands EMPTY and relaxed, five fingers. In the two back views, show the back of the hands, never the palms.

VERY IMPORTANT:
- It is the same person in all five views: same face, hair, clothes, colors, height and proportions. Every detail matches in every view and stays on the same side of the body.
- All five at the same size, heads at the same height and feet on the same line.
- Clean dark outline and soft shading like the hero, big expressive eyes. Sharp, finished, detailed art. Not pixelated, no blur, no 3D look.
- Do not copy the hero's face, hair, clothes, armor or bags. Do not draw the hero.

BACKGROUND: flat solid pure magenta (#FF00FF) everywhere. No floor, no shadow on the ground, no glow, no text, no lines, no frames. No magenta or pink light on the character. Whole body visible, with empty space between the views; they never touch each other.

Wide 16:9 image, maximum resolution (4K).'''
def c(n,a,f,h,r,s,extra=''): return f'NAME: {n}.\nAGE AND SIZE: {a}.\nFACE: {f}.\nHAIR: {h}.\n{extra}CLOTHES: {r}.\nSHOES: {s}.'
PV=[('Rosa','A florista',c('Rosa, a friendly florist woman',"about 30 years old, soft curvy body, about 97% of the hero's height, body 3.4 heads tall",'brown skin, warm brown eyes, kind smile','wavy dark brown hair tied in a low side bun, a red flower behind the ear','green dress with short sleeves down to the ankles, beige apron with two pockets, small leaves embroidered on the apron','brown leather shoes')),
('Damião','O fazendeiro',c('Damião, a strong and calm farmer',"about 40 years old, broad and muscular, about 106% of the hero's height, body 3.5 heads tall",'tanned skin, brown eyes, thick short brown beard, honest smile','short brown hair under a wide straw hat with a red band','checked orange shirt with rolled sleeves, worn blue overalls with one patch on the knee','big muddy brown boots')),
('Celeste','A lavadeira',c('Celeste, a hard working and cheerful washerwoman',"about 35 years old, sturdy body, about 96% of the hero's height, body 3.4 heads tall",'light skin, rosy cheeks, blue eyes, tired but happy smile','golden blond hair in a bun under a white headscarf, two loose locks in front','light blue blouse with sleeves rolled up to the elbows, long brown skirt, wet white apron','simple brown shoes')),
('Tomás','O mensageiro',c('Tomás, a fast young messenger',"about 20 years old, slim, about 102% of the hero's height, body 3.6 heads tall",'light skin with freckles, green eyes, lively smile','red hair, short and wind blown, under a dark green cap with one orange feather','dark green jacket with brass buttons, thin belt, beige trousers, brown leather mail bag at the left hip with its strap across the chest','tall brown boots')),
('Dona Marta','A vovó',c('Dona Marta, a sweet grandmother',"about 75 years old, short and round, slightly bent back, about 85% of the hero's height, body 3.2 heads tall",'light wrinkled skin, small round golden glasses, grey eyes, tender smile','white hair in a bun','long grey dress, knitted wine red shawl over the shoulders closed with a small golden brooch','soft dark slippers')),
('Seu Bento','O pescador',c('Seu Bento, an old and good humored fisherman',"about 70 years old, strong arms, round belly, about 97% of the hero's height, body 3.4 heads tall",'dark brown wrinkled skin, brown eyes, full white beard, wide smile','short white hair under a blue knitted hat','white shirt with blue stripes and long sleeves, open yellow oilskin vest, grey trousers rolled up','heavy dark rubber boots')),
('Kael','O bardo, linhagem do lobo',c('Kael, a charming young bard, beast man of the wolf race',"about 25 years old, slim and elegant, about 104% of the hero's height, body 3.6 heads tall",'light tan skin, golden eyes, half smile with one small fang','long dark grey hair in a low ponytail. Two dark grey wolf ears on top of the head, and NO human ears','burgundy red tunic with golden trim and wide sleeves, short slate blue cape, brown belt, dark trousers','tall dark brown boots','TAIL: one fluffy dark grey wolf tail coming out at the lower back, visible in every view.\n')),
('Nina','A leiteira, linhagem do coelho',c('Nina, a gentle milkmaid, beast woman of the rabbit race',"about 22 years old, soft body, about 94% of the hero's height without the ears, body 3.4 heads tall",'light skin, rosy cheeks, brown eyes, shy smile','short cream blond hair. Two long white rabbit ears standing up, and NO human ears','white blouse with short puffed sleeves, blue bodice laced in front, long cream skirt with a blue border','brown leather shoes','TAIL: one small round white rabbit tail at the lower back.\n'))]
NO=[('Barão Valdemar','O barão orgulhoso',c('Baron Valdemar, a proud and elegant baron',"about 50 years old, tall and upright, about 110% of the hero's height, body 3.6 heads tall",'light tan skin, sharp brown eyes, serious look, short pointed black beard','black hair combed back with grey temples, no hat and no crown','long charcoal coat with golden embroidery, thick brown fur collar, mustard yellow cape down to the calves, black gloves','polished black boots')),
('Duque Otaviano','O duque vaidoso',c('Duke Otaviano, a fat and vain duke',"about 50 years old, very round belly, thin legs, about 101% of the hero's height, body 3.4 heads tall",'light skin, very rosy cheeks, small grey eyes, big curled grey moustache, satisfied smile','short grey hair under a wine red hat with one big white feather','wine red velvet coat with golden buttons over the belly, white ruffled collar and cuffs, brown belt, cream knee trousers, white stockings','black shoes with a golden buckle')),
('Duquesa Helena','A duquesa',c('Duchess Helena, an elegant and refined duchess',"about 45 years old, slim waist, about 103% of the hero's height, body 3.6 heads tall",'light skin, green eyes, calm superior smile, small pearl earrings','silver blond hair in a tall bun decorated with pearls','emerald green gown with a wide skirt to the floor and golden embroidery, golden necklace with a red gem, long white gloves','cream shoes, almost hidden by the skirt')),
('Lady Aurora','A jovem da tiara',c('Lady Aurora, a kind and dreamy young noble lady',"about 20 years old, delicate, about 99% of the hero's height, body 3.5 heads tall",'light skin, big blue eyes, sweet smile','long wavy golden hair down to the waist, small silver tiara with a blue gem','sky blue gown with small silver stars, wide white sleeves, white belt, skirt to the floor','light grey shoes, almost hidden by the skirt')),
('Lorde Cássio','O lorde da capa azul',c('Lord Cássio, a handsome and confident young nobleman',"about 28 years old, athletic, about 109% of the hero's height, body 3.7 heads tall",'dark brown skin, amber eyes, confident smile','short curly black hair','white coat with golden buttons and golden shoulder pads, brown belt with an empty sword sheath on the left side, royal blue half cape on the back, dark blue trousers','tall black boots')),
('Conselheiro Silvano','O conselheiro',c('Counselor Silvano, a thin and wise royal advisor',"about 65 years old, thin, slightly bent, about 105% of the hero's height, body 3.6 heads tall",'light wrinkled skin, serious grey eyes, long straight grey beard down to the chest','bald on top with grey hair on the sides','long dark blue robe with silver patterns on the border and wide sleeves, silver chain on the chest, dark belt','dark shoes, almost hidden by the robe'))]
if __name__=='__main__':
    P='/home/claude/envio/duplas/';s=open('/home/claude/envio/npcs/index.html').read();cab=s[:s.index('<header')].replace('Donos das oficinas','Cidadãos do Reino Nobre');js=s[s.index('<script>'):];n=[0]
    def it(t,d,p): n[0]+=1;return f'<article class="item" id="p{n[0]}"><h2>{t}</h2><p>{d}</p><div><button type="button">Copiar pedido</button></div><details><summary>Ver o texto</summary><pre>{html.escape(p)}</pre></details></article>'
    g=base64.b64encode(cv2.imencode('.jpg',cv2.resize(m,(900,502),interpolation=3),[1,86])[1]).decode();vz='NAME: (name and one word about the personality).\nAGE AND SIZE: (age, body type), about (number)% of the hero\'s height, body (number) heads tall.\nFACE: (skin, eyes, expression).\nHAIR: (color, length, style, ornament).\nCLOTHES: (each piece and its color).\nSHOES: (type and color).'
    sec=lambda t,L:f'<h2 style="margin:28px 0 4px">{t}</h2>'+''.join(it(a,d+'.',U%c_) for a,d,c_ in L)
    open(P+'index.html','w').write(cab+f'''<header class="band topo"><div class="in"><h1>Cidadãos do Reino Nobre</h1><p>Um pedido para cada personagem, com as cinco direções em uma imagem só. A Bia já está pronta.</p></div></header>
<section class="band passos"><div class="in"><h2>Como gerar</h2><ol><li>Abra uma conversa nova no Gemini para cada personagem.</li><li>Anexe só a <b>jin-referencia.png</b>.</li><li>Copie o pedido e gere na maior qualidade.</li><li>Mande a imagem aqui, sem recortar.</li></ol><img alt="Jin nas cinco direções" style="display:block;width:100%;height:auto;margin-top:16px;border-radius:6px" src="data:image/jpeg;base64,{g}"></div></section>
<main class="band"><div class="in">{sec('Crianças',pcri.C)}{sec('Gente do povo',PV)}{sec('Nobreza',NO)}<h2 style="margin:28px 0 4px">Para criar outros</h2>{it('Pedido universal','O mesmo texto, com a descrição em branco para preencher.',U%vz)}</div></main>
'''+js);print(n[0],s.count('x'))
