# Referências e catálogo (PLN-002–005, PLN-012–013)

## Origem e limitação
11 imagens fornecidas pelo usuário foram analisadas; ver [catálogo visual](06-catalogo-visual.md) para metadados, classificação e decisões individuais. Pasta local não acessada diretamente; responsável confirmou que os anexos representam sua totalidade em 17/12/2026. Referências específicas das Cavernas de Cristal serão definidas posteriormente. Recursos do repositório abaixo identificados por nomes e código, sem inspeção visual completa. Licenças das referências não verificadas: inspiração apenas.

## Recursos existentes
Raiz: assets/sprites/environments/mundo/. Confirmar aparência, dimensões e transparência antes de reaproveitar.

| Arquivos | Uso candidato | Decisão |
|---|---|---|
| tiles-vales.png | grama, terra, água, flores; atlas usado pelo código com células 32 px | reutilizar; preservar identidade visual da casa |
| calcamento.png, pedras-do-caminho.png | caminhos | reaproveitar calçamento da propriedade e ajustar conexões quando necessário |
| carvalho.png, arvore.png, bosque.png | árvores e massas vegetais | avaliar variações de bosque |
| arbusto-branco.png, arbusto-florido.png | vegetação | reutilizar na entrada da floresta |
| rochas.png | rochas | avaliar para transição montanhosa |
| casa.png, cercas.png, porteira.png, horta.png, jardim.png, alvenaria.png | propriedade/estruturas | reutilizar a propriedade existente; não duplicar a casa de Kiro |
| arredores-de-kiro-dia.png, interior-casa-de-kiro.png | arte existente | reutilizar; adaptar apenas conforme necessidade de integração |
| boneco-de-treino.png, fogueira-64.png | objetos existentes | preservar; avaliar fogueira fora da casa |

## Lacunas candidatas
Dimensões propostas, não medidas; referências vinculadas abaixo; medidas finais pendentes. PNG RGBA para objetos e atlas com transparência quando necessária. Animações em folhas separadas.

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

## Vínculo adicional de recursos e referências
| Referências | Assets originais a produzir | Destino |
|---|---|---|
| REF-008 | portal-fortificado, ameias, hera | entrada |
| REF-009 | copas-densas, troncos-retorcidos, raizes | coração/profunda |
| REF-001/010 | arvore-ancestral, abertura, degraus, lanterna, vagalumes | clareira |
| REF-004 | ponte-pedra, pilares, espuma, agua-corrente, margens | rio |
| REF-003/007 | arcos, colunas, torre-circular, entulho, hera | ruínas |
| REF-002/005 | passarela-madeira, postes-corda, casas-abandonadas, poco, nevoa | pântano/povoado |
| REF-011 | penhasco, boca-caverna, trilha-bifurcada | montanhas |
| REF-006 | abobadas, piso-rachado, velas, pilares | ruínas subterrâneas/santuário |
| Sem referência direta | cristais, minas, abismos, criaturas, arena | cavernas; direção original pendente |
