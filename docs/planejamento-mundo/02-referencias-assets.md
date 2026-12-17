# Referências e catálogo (PLN-002–005, PLN-012–013)

## Origem e limitação
A pasta ~/Projetos/github/referencias/mapas é local e não foi encontrada na árvore do repositório. A inspeção abaixo é de nomes e referências no código, não uma análise visual dos PNGs. Nenhuma referência externa foi presumida.

Inventário a preencher para cada imagem local (inclusive subpastas): caminho relativo, SHA-256, largura×altura, região/sub-região, perspectiva, paleta, materiais, vegetação, caminhos, iluminação, POIs, recortes úteis, uso permitido/licença, decisão (reutilizar/adaptar/rejeitar) e justificativa. Registrar contagem total e cobertura; imagens rejeitadas também constam. Preservar originais.

## Recursos existentes
Raiz: assets/sprites/environments/mundo/. Confirmar aparência, dimensões e transparência antes de reaproveitar.

| Arquivos | Uso candidato | Decisão |
|---|---|---|
| tiles-vales.png | grama, terra, água, flores; atlas usado pelo código com células 32 px | reutilizar sem alterar arte da casa |
| calcamento.png, pedras-do-caminho.png | caminhos | manter calçamento da propriedade; avaliar outros fora |
| carvalho.png, arvore.png, bosque.png | árvores e massas vegetais | avaliar variações de bosque |
| arbusto-branco.png, arbusto-florido.png | vegetação | reutilizar na entrada da floresta |
| rochas.png | rochas | avaliar para transição montanhosa |
| casa.png, cercas.png, porteira.png, horta.png, jardim.png, alvenaria.png | propriedade/estruturas | preservar existentes; só reutilizar cópias ou instâncias fora |
| arredores-de-kiro-dia.png, interior-casa-de-kiro.png | arte existente | intocáveis |
| boneco-de-treino.png, fogueira-64.png | objetos existentes | preservar; avaliar fogueira fora da casa |

## Lacunas candidatas
Dimensões propostas, não medidas; referências locais pendentes para cada linha. PNG RGBA para objetos e atlas com transparência quando necessária. Animações em folhas separadas.

| Região | Nome sugerido | Dimensão base | Animação |
|---|---|---|---|
| Entrada/bosque | folhas-terra.png, raizes.png, troncos-caidos.png | tiles 32; objetos 64–128 | não |
| Coração | arvore-antiga-tronco.png, arvore-antiga-copa.png, cogumelos-luz.png | objetos 128–512 | brilho opcional |
| Árvore ancestral | arvore-ancestral.png, runas.png | 256–512; runas 32–64 | energia |
| Rio | margens-rio.png, agua-corrente.png, ponte-madeira.png, cachoeira.png | tiles 32; ponte modular | água |
| Ruínas | parede-ruina.png, coluna-quebrada.png, altar.png | tiles 32; objetos 64–128 | não |
| Pântano (opcional) | lama.png, agua-rasa.png, arvore-retorcida.png | tiles 32; objetos 128–256 | água |
| Montanhas | rocha-terreno.png, penhasco.png, entrada-caverna.png | tiles 32; objetos 128–256 | não |
| Cavernas superiores | piso-caverna.png, parede-caverna.png, estalagmite.png, minerio.png | tiles 32; objetos 64–128 | não |
| Cristais | cristal-azul.png, cristal-verde.png, cristal-roxo.png | 64–128 | brilho |
| Minas | trilhos.png, suporte-madeira.png, carrinho.png | tiles 32; objetos 64–128 | opcional |
| Inundadas | agua-subterranea.png, ponte-rocha.png, fungos-luz.png | tiles 32; objetos 64–128 | água/brilho |
| Profundas | abismo.png, rocha-monumental.png | tiles 32; objetos 128–512 | opcional |
| Santuário/chefe | portao-ancestral.png, estatua-dragao.png, piso-runico.png | tiles 32; objetos 128–256 | energia |
| Criaturas/NPCs | folhas direcionais por ação | 128×128 por quadro como base, exceções justificadas | sim |

## Padrão de assets
Perspectiva superior em três quartos, luz superior coerente, escala pelo personagem renderizado, contornos legíveis, paleta regional coerente; sem sombra externa embutida quando dinâmica. Tiles sem bordas perceptíveis, cantos internos/externos e variantes; atlas com padding, nearest, âncora de chão, colisão na base; copa independente quando necessário. Validar em zoom real, dia/noite e emenda de página antes de aprovar. Registrar origem e licença; não publicar referências locais indiscriminadamente.
