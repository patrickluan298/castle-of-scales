# Castle of Scales

Protótipo de um Action RPG 2D top-down para iOS, em português, feito em Godot 4.8 estável, GDScript e renderizador Compatibility.

## Como jogar

1. Importe `project.godot` no Godot 4.8 e pressione **F5**. Em uma partida nova, Kiro começa dentro de casa.
2. Aproxime-se da porta ao sul e interaja para sair. Kiro aparece na escada, de costas para a porta. Desça pelo caminho de pedras, siga pelo lado esquerdo e abra o baú junto à pilha de lenha.
3. Abra o inventário e equipe a espada de treino. Feche o inventário, contorne a casa e vá até a clareira ao norte.
4. Vire Kiro na direção do boneco e ataque de perto. Cada acerto válido concede **5 XP**. O primeiro também conclui a missão e concede o bônus único de **40 XP**.
5. Depois do treino, desça pelo portão sul do quintal e siga ao sul do cruzamento até a **Trilha do Vale**. O caminho oeste termina em uma barreira natural. O mirante fica no desvio ao sul. Nas ruínas, esquive quando o golpe da sentinela estiver prestes a atingir Kiro e aproveite a recuperação dela para atacar.
6. Derrote a sentinela para ganhar **60 XP** e reduzir o custo da esquiva de 28 para 18 de estamina. Kiro chega ao **nível 2** ao acumular 100 XP. A vitória libera o atalho ao norte das ruínas e a passagem leste do cruzamento para a **Margem Leste**. Para voltar à casa, siga o calçamento ao norte e interaja com a porta.
7. Procure **Brasa** no desvio do mirante, ao sul da trilha. Após ser recrutado, ele acompanha Kiro entre áreas. Use **B** ou o botão **Brasa · Esperar** para deixá-lo no lugar. Volte à mesma área e use **Brasa · Seguir** para chamá-lo de novo. Na Margem Leste, aproxime Brasa da inscrição para que ele a ilumine.
8. Na Margem Leste, atravesse o rio para abrir o **portão do abrigo**, um atalho para casa. Quando o vau fechar, siga a sinalização para usar a ponte alta ao norte.

| Plataforma | Mover | Interagir | Inventário | Atacar | Esquivar | Fúria |
| --- | --- | --- | --- | --- | --- | --- |
| Desktop | WASD ou setas | E | I | F | Espaço | G |
| iPhone em paisagem | Controle virtual à esquerda | Interagir | Inventário | Atacar | Esquivar | Fúria |

Interaja para abrir ou fechar os baús da casa e do quintal. O jogo salva o estado de cada tampa. Na primeira abertura do baú do quintal, Kiro recolhe a espada de treino.

Na casa, recolha as duas **poções de cura** junto à cama. Abra o inventário e pressione **U** ou selecione **Usar**. Uma poção recupera até **35 de vida** e é consumida apenas quando Kiro precisa de cura. Use **Enter** ou **Equipar** para equipar a espada e **I**, **Esc** ou **Fechar** para sair do inventário. No desktop, `godot --path . -- --touch` exibe a interface de toque.

Ataques e esquivas consomem estamina, que se recupera após uma pausa. Acertos na sentinela e esquivas no último instante carregam fúria. Quando a barra enche, use a técnica de fúria para desferir um golpe mais forte.

O jogo salva ao trocar de área, receber dano, recolher ou usar poções e avançar nas missões. A vida atual acompanha Kiro entre áreas. Ao cair em combate, ele retorna à casa com a vida restaurada e o progresso preservado. Ao reabrir no exterior, Kiro volta ao último ponto caminhável salvo, com o inventário, o progresso de Brasa e as rotas disponíveis à hora registrada. Se a cheia bloquear esse ponto, ele reaparece junto ao vau, em terra firme. Se aparecer **Falha ao salvar**, use **Tentar novamente** ou pressione **T**.

O relógio do mundo começa às **08:00**. Um segundo de jogo ativo avança três minutos no vale. O relógio pausa enquanto o inventário está aberto ou o aplicativo está em segundo plano. A hora é gravada nas trocas de área, a cada 10 segundos de jogo ativo e ao sair pela janela ou colocar o aplicativo em segundo plano.

Na **Trilha do Vale**, chove entre **10:00 e 12:00** do jogo, com transições graduais de áudio e iluminação. A chuva encurta a visão de Kiro e da sentinela. O aviso do golpe e os indicadores de combate aparecem acima dos efeitos de chuva.

A **Margem Leste** está **uma hora à frente do Vale**. No horário da margem, o aviso da cheia começa às **11:15**, o vau fecha às **11:30** e reabre às **14:00**. A ponte alta permanece disponível.

Para testar dano e morte na cena jogável, execute `godot --path . -- --testar-animacoes`. Pressione **J** para dano, **K** para morte e **R** para recarregar a cena.

## Estrutura

A casa usa uma cena própria. O quintal, a Trilha do Vale e a Margem Leste compõem `scenes/mundo_exterior.tscn`, com uma câmera, um HUD e um Kiro compartilhados durante a exploração. O piso usa camadas de tiles globais, com paginação visual pela câmera. As cenas de setor carregam objetos e colisões. Para conectar um setor, cadastre seus limites, sua área e suas passagens em `scripts/mapa_exterior.gd` e, quando houver objetos próprios, associe a cena do setor.

A arte da casa e do quintal fica em `assets/sprites/environments/` e a lareira usa oito quadros de `fogueira-64.png`. Os sprites de repouso, caminhada, ataque, dano e morte do Kiro ficam em `assets/sprites/characters/kiro/128/`, com quadros de 128×128 nas oito direções. O ataque usa três folhas alinhadas para corpo, espada e luva. Os sprites dos personagens Kiro, Brasa (`dragao-bebe`) e Bernathor são mantidos exclusivamente em suas pastas `128/`. Brasa usa quadros de 128×128 com escala visual 0,5 para preservar seu tamanho no mundo. Os colisores são editáveis no Godot.

## Verificações no Linux

- Importação e abertura da casa de Kiro por F5 no Godot 4.8, em uma cópia limpa.
- Percurso por teclado e toque simulado, da casa até o boneco, com abertura do baú, coleta, equipamento da espada, retorno à casa e nova saída.
- Interface em janela horizontal com interação pela porta enquanto outro dedo simulado mantém o controle virtual pressionado.
- Conferência dos colisores do mobiliário, da casa, das cercas, da lenha, do canteiro, dos barris, do baú e do boneco, com passagem livre pelos caminhos.
- Validação da animação da lareira, da interação por proximidade, do bloqueio de movimento no inventário e da conclusão somente com um golpe em alcance e na direção do alvo.

Os comandos abaixo verificam a importação e o carregamento da cena em modo headless.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --quit-after 30
```

Após importar, execute `bash tests/tutorial.sh`. A suíte usa teclado e toque simulado, salvamentos temporários e reabertura em processos separados. Ela cobre o tutorial, o combate, a chuva, a cura, os fusos, Brasa, a travessia contínua, a descarga dos setores, a retomada no ponto salvo e a migração de partidas antigas. A etapa de colisões verifica os sólidos e as divisas dos sete setores, caminhada e esquiva no batente, abertura das passagens e colisão do rio com o vau aberto e alagado. Veja a [auditoria de colisões](docs/auditoria-colisoes.md) para o escopo e o comando isolado.

## Pendente em iPhone físico

Exporte em um Mac com Xcode e os modelos de exportação da mesma versão do Godot. Em **Projeto → Exportar**, adicione um preset **iOS**, informe o Team ID e o identificador de pacote e execute no iPhone pelo Xcode. [Documentação de exportação para iOS](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html)

No iPhone, confira a instalação, as duas rotações horizontais, a área segura, o multitoque com o controle pressionado, a resposta dos botões e a fluidez durante a exploração e o ataque.

## Arte da abertura

O interior e o quintal diurno foram criados com a ferramenta integrada de geração de imagens. O [quintal](assets/sprites/environments/arredores-de-kiro-dia.png) e o [interior](assets/sprites/environments/interior-casa-de-kiro.png) são recursos locais do Godot.

<details>
<summary>Prompts de geração</summary>

**Quintal**

```text
Use case: game asset, original raster environment for the playable yard around Kiro's cabin. The attached daytime cabin is a reference for wooden siding, charcoal slate roof, centered south porch, lush garden and path. Generate a new image as a continuous 3:2 landscape overhead top-down RPG level background, orthographic at a steep 65-degree angle, true detailed 32-bit pixel art with carefully clustered crisp pixels and no blur. Grass fills the entire canvas edge to edge; no horizon or sky. Keep almost the whole property playable and visible from above. Cabin is a single modest building around the center of the image, positioned within x 32–66 percent and y 31–64 percent, with its front steps centered at x 50 percent y 66 percent. Dark blue-black gabled roof with rows of slate and a stone chimney, warmly lit timber facade, planter boxes, south porch and door. Clearly readable broad pale rounded cobblestone paths from the porch south through the middle and wrapping all the way around the left and right of the building; well-separated from bushes, with plenty of walkable grass. Leave a clear grassy area behind the house (roughly x 40–65 percent, y 14–29 percent) for a separately placed interactive training dummy. Left of the house near x 24 percent and y 51 percent render a recognizable stack of cut logs and leave an open patch directly south of it for a separately placed treasure chest. One big textured oak near the upper right at x 78 percent y 27 percent, garden and two wooden barrels towards lower right, short garden fencing around the property edges. Sunlit late-morning vibrant woodland greens, honey brown timber, smoky blue slate, cream gravel. Use rich saturated colors, coherent scale suitable for a ~45px playable character, deliberate texture on wood and stone. A whole playable level, not a frontal illustration. No character, no training dummy, no chest, no fire effects, no UI, no text, no logos, no borders.
```

**Interior**

```text
Use case: original raster environment background for a Godot 2D RPG. Refer to the attached two cabin interior images for warm wood, woven burgundy rug, teal bed, windows, books and stone fireplace; make a new environment only. 5:3 landscape, steep orthographic top down game map at 65 degrees showing one complete cabin room with playable floor and visible furniture footprints. Detailed genuine pixel art with crisp pixel clusters, warm wood tones and sparse amber daylight; no perspective horizon. The visible room fills x 14–86 percent and y 14–85 percent. Horizontal wooden floorboards; back wall with two daylight windows across y 16–28 percent. Single teal-blanketed bed on left around x 25 percent, y 40–58 percent. Large central burgundy rug with small repeated gold diamond pattern between x 38–63 percent and y 53–75 percent with open walking space; simple wooden table with pottery just beneath the back window around x 53 percent y 36–44 percent. Absolutely no paper, note, scroll or quest marker. At upper right around x 76 percent y 38 percent a stone fireplace, OPEN EMPTY dark firebox with a small pile of logs at its base; the fire will be animated by the game, so no drawn flame. Bookshelf at x 77 percent y 63–71 percent. One clear south/bottom door opening exactly near the center x 50 percent with a short flight of steps towards the bottom edge, open gap in wall at x 46–54 percent. Leave routes with ample floor space around the rug and to the bottom door. Subtle dark evergreen grass outside the cutaway room. No player, no characters, no HUD, text, watermarks, overlay or interface. Warm atmospheric and richly detailed, entirely original, designed so furniture silhouettes can inform game colliders.
```

</details>
