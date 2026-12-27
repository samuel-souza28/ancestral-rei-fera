import html,cv2,base64
U='''The attached image is the hero of my 2D game, shown standing in four directions. Use it as the ONLY reference for the art style, the body construction and the four directions.

Create ONE image with a NEW character of the same game, a child of the city. The child must look like it was drawn by the same artist, for the same game.

=== CHARACTER ===
%s
=== END OF CHARACTER ===

THE FOUR VIEWS, side by side in one row, from left to right, exactly the same directions as the hero:
1) front
2) three quarter front, turned to the right
3) side view, facing right
4) back

BODY: a real child, not a small adult: bigger head compared to the body, round cheeks, small nose, short arms and legs, narrow shoulders. Follow the age and size written above. In the picture the child is drawn large, filling most of the height; the size above is for the proportions.

POSE: standing still and relaxed, feet flat on the ground, slightly apart. Arms hanging down, a little away from the body, with a clear space between arms and clothes. Hands EMPTY and relaxed, five fingers. Seen from the back, show the back of the hands, never the palms.

VERY IMPORTANT:
- It is the same child in all four views: same face, hair, clothes, colors, height and proportions. Every detail of the clothes matches in every view and stays on the same side of the body.
- All four at the same size, heads at the same height and feet on the same line.
- Clean dark outline and soft shading like the hero, big expressive eyes. Sharp, finished, detailed art. Not pixelated, no blur, no 3D look.
- Do not copy the hero's face, hair, clothes, armor or bags. Do not draw the hero.

BACKGROUND: flat solid pure magenta (#FF00FF) everywhere. No floor, no shadow on the ground, no glow, no text, no lines, no frames. No magenta or pink light on the character. Whole body visible, with wide empty space between the four views.

Wide 16:9 image, maximum resolution (4K).'''
Q='''Perfect. Now draw the same child alone in one more direction: three quarter BACK view, turned to the right. We see the back and a little of the right cheek. Same size, same clothes, same colors, same hair, same style, hands empty, same flat pure magenta background, no shadow, 16:9, maximum resolution.'''
C=[('Nico','O travesso, 8 anos','''NAME: Nico, a mischievous boy.
AGE AND SIZE: 8 years old, thin, about 73% of the hero's height, body 3.8 heads tall.
FACE: light skin, big brown eyes, naughty half smile, a small bandage on the left cheek.
HAIR: messy short brown hair, soft tufts, one tuft standing up on top. Softer and shorter than the hero's hair.
CLOTHES: green shirt with short sleeves, brown suspenders crossing at the back, brown short trousers with folded hems, a scratched knee.
SHOES: white socks and worn brown shoes.'''),
('Téo','O menorzinho, 4 anos','''NAME: Téo, a sweet and curious little boy.
AGE AND SIZE: 4 years old, the smallest child of the city, chubby, about 57% of the hero's height, body 3.2 heads tall, round belly, very short legs.
FACE: light skin, very round pink cheeks, big blue eyes, small surprised smile.
HAIR: curly golden blond hair, short and fluffy.
CLOTHES: blue tunic with long sleeves and a golden border, thin brown belt, beige trousers.
SHOES: small soft brown boots.'''),
('Mila','Fera da linhagem do lobo, 9 anos','''NAME: Mila, a brave and playful beast girl of the wolf race.
AGE AND SIZE: 9 years old, agile, about 77% of the hero's height, body 3.9 heads tall.
FACE: brown skin, big golden eyes, confident smile with one small fang.
HAIR: messy silver grey hair down to the jaw. Two grey wolf ears on top of the head with light fur inside, and NO human ears.
TAIL: one fluffy grey wolf tail with a lighter tip, coming out at the lower back, visible in every view.
CLOTHES: cream shirt with short sleeves, open red vest, brown belt, dark blue short trousers.
SHOES: white socks and dark brown ankle boots.'''),
('Caio','O jornaleiro, 11 anos','''NAME: Caio, a smart newspaper boy.
AGE AND SIZE: 11 years old, the tallest child, slim, about 82% of the hero's height, body 4.1 heads tall.
FACE: dark brown skin, brown eyes, friendly open smile.
HAIR: short curly black hair under a flat cap in khaki brown.
CLOTHES: white shirt with sleeves rolled up to the elbows, brown vest with buttons, long grey trousers, a cloth bag at the left hip with its strap across the chest, two rolled newspapers inside the bag with no readable text.
SHOES: dark brown laced shoes.'''),
('Lívia','A menina nobre, 8 anos','''NAME: Lívia, a polite and dreamy noble girl.
AGE AND SIZE: 8 years old, delicate, about 71% of the hero's height, body 3.8 heads tall.
FACE: light skin, big violet eyes, soft shy smile.
HAIR: long straight black hair down to the middle of the back, short bangs, a big wine red bow on the back of the head.
CLOTHES: elegant sky blue dress with short puffed sleeves, white lace collar, golden belt and golden trim on the hem, skirt down to the knees.
SHOES: white stockings and white shoes with a small golden buckle.''')]
if __name__=='__main__':
    P='/home/claude/envio/duplas/';s=open('/home/claude/envio/npcs/index.html').read();cab=s[:s.index('<header')].replace('Donos das oficinas','Cidadãos do Reino Nobre');js=s[s.index('<script>'):]
    b=lambda f,w:'data:image/jpeg;base64,'+base64.b64encode(cv2.imencode('.jpg',cv2.resize(f,(w,int(f.shape[0]*w/f.shape[1])),interpolation=3),[1,86])[1]).decode()
    n=[0]
    def it(t,d,p,im='',bt='Copiar pedido'):
        n[0]+=1;return f'<article class="item" id="p{n[0]}"><h2>{t}</h2><p>{d}</p>{im}<div><button type="button">{bt}</button></div><details><summary>Ver o texto</summary><pre>{html.escape(p)}</pre></details></article>'
    jin=f'<img alt="Jin em quatro vistas" style="display:block;width:100%;max-width:100%;height:auto;margin-top:16px;border-radius:6px" src="{b(cv2.imread(P+"jin-referencia.png"),900)}">'
    vazio='NAME: (name and one word about the personality).\nAGE AND SIZE: (age, body type), about (number)% of the hero\'s height, body (number) heads tall.\nFACE: (skin, eyes, expression).\nHAIR: (color, length, style, ornament).\nCLOTHES: (each piece and its color).\nSHOES: (type and color).'
    corpo=it('Quinta vista','Serve para todas. Peça <b>na mesma conversa</b>, depois que a folha de quatro ficar boa.',Q)+'<h2 style="margin:28px 0 4px">Pedidos prontos</h2>'+''.join(it(a,d+'. Já com a descrição e o tamanho.',U%c) for a,d,c in C)+it('Pedido universal','Para uma criança nova: troque só o trecho entre CHARACTER e END OF CHARACTER.',U%vazio)
    open(P+'index.html','w').write(cab+f'''<header class="band topo"><div class="in"><h1>Cidadãos do Reino Nobre</h1><p>Crianças: um pedido para cada, só com o Jin de referência. A Bia já está pronta.</p></div></header>
<section class="band passos"><div class="in"><h2>Como gerar</h2><ol><li>Abra uma conversa nova no Gemini para cada criança.</li><li>Anexe só a <b>jin-referencia.png</b>.</li><li>Copie o pedido da criança e gere.</li><li>Gostou? Na mesma conversa, peça a quinta vista.</li><li>Mande as duas imagens aqui.</li></ol>{jin}</div></section>
<main class="band"><div class="in">{corpo}</div></main>
'''+js);print(n[0],len(U%C[0][2]))
