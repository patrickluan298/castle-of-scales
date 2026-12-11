# Castle of Scales

Protótipo de um Action RPG 2D top-down para iOS, em português. A primeira cena acontece na casa do guincho, enquanto os moradores do vale fogem da cheia em direção ao castelo e a ponte continua erguida. A sequência vai da entrada à leitura do bilhete de Mara. Kiro pode usar a animação de ataque com espada durante a exploração. Dano, inventário e os demais capítulos ficam para etapas posteriores.

## Como jogar

1. No **Godot 4.8 estável** (edição padrão), importe o arquivo `project.godot` pelo gerenciador de projetos.
2. Abra o projeto e pressione **F5**. A casa do guincho é a cena principal.
3. Caminhe até o ovo sobre o casaco de Mara e interaja. Brasa sai da casca, dá um sopro azul e desce da mesa para seguir Kiro. Contorne o suporte da alavanca, aproxime-se da inscrição luminosa na parede e interaja de novo. O bilhete fica aberto na tela final. Para rejogar, pare a execução e pressione F5 novamente.

O projeto usa GDScript e o renderizador Compatibility. Kiro usa sprites em pixel art, o cenário provisório é desenhado pelo Godot e os efeitos sonoros são sintetizados. A área de jogo tem proporção 5:3, preservada quando a tela é mais larga, e permite as duas rotações horizontais em dispositivos móveis.

## Controles

| Plataforma | Mover em oito direções | Interagir | Atacar |
| --- | --- | --- | --- |
| Desktop | WASD ou setas | E ou Espaço | F |
| iPhone | Arraste o controle virtual à esquerda | Toque em Interagir | Toque em Atacar |

A ação de interação fica disponível quando Kiro está ao alcance do ovo ou do bilhete. No desktop, `godot --path . -- --touch` permite exibir a interface tátil para inspeção.

## Estrutura do projeto

As cenas ficam em `scenes/` e os scripts em `scripts/`. Os sprites de Kiro ficam em `assets/sprites/characters/kiro/`. No ataque, corpo, espada e luva usam a mesma célula de 64×64 e são desenhados nessa ordem. Os sprites de Brasa ficam em `assets/sprites/characters/dragao-bebe/`, com uma subpasta para cada animação. As outras categorias de sprites ficam em `assets/sprites/`. Música e efeitos sonoros têm pastas em `assets/audio/`, e fontes e shaders ficam em `assets/fonts/` e `assets/shaders/`.

## Verificado no Linux

- Importação no Godot 4.7.2, inicialização da cena principal por F5 no editor e carregamento em uma cópia limpa em modo headless.
- Percurso completo com eventos de teclado, incluindo as oito direções, velocidade diagonal, câmera, colisão com o suporte e a parede e interação por proximidade.
- Percurso completo em janela horizontal com toques simulados, incluindo arrastar o controle, tocar no botão com outro dedo e cancelar o toque sem deixar movimento ativo.
- Capturas da entrada, do sopro e da tela final conferidas. O bilhete exibe a mensagem integral do enredo e sua leitura encerra o movimento.

Estes comandos verificam a importação e o carregamento da cena em modo headless.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --quit-after 30
```

## Pendente no iPhone

Em um Mac com Xcode, instale os modelos de exportação da mesma versão do Godot. Adicione um preset **iOS** em **Projeto → Exportar**, preencha o Team ID e o identificador de pacote, exporte e execute no iPhone pelo Xcode. [Documentação oficial de exportação para iOS](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_ios.html)

No aparelho, valide a instalação e a abertura, as duas rotações horizontais, a área segura junto ao recorte e ao indicador de início, o uso simultâneo dos dois controles, o áudio, a fluidez e a leitura do bilhete.
