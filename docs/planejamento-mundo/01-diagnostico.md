# Diagnóstico técnico (PLN-001)

Inspeção estática do commit cb043cbca95618558afa1b4e8350d2772db92e51.

| Sistema | Evidência | Decisão |
|---|---|---|
| Engine | project.godot: features 4.8, GL Compatibility, viewport 1000×600 | Manter compatibilidade |
| Mundo contínuo | scenes/mundo_exterior.tscn; scripts/mapa_exterior.gd: SETORES, PASSAGENS, CAMINHOS | Estender registro global, não criar outro exterior paralelo |
| Streaming lógico | scripts/mundo_exterior.gd: antecedência 484 px, margem de descarregamento 192 px, cache 4 cenas, carregamento em thread e montagem urgente | Reutilizar; medir antes de ajustar parâmetros |
| Streaming visual | scripts/terreno_exterior.gd: TILE=32, PAGINA=256, margem visual 256, páginas 8×8 tiles | Manter distinção entre páginas e setores; ampliar perfis de bioma |
| Terreno | TileMapLayer para grama, terra, água; calçamento e vegetação como nós; amostragem de cantos globais, atlas com padding | Reutilizar; ampliar máscaras de terreno e atlas, permitindo ajustes de integração na propriedade existente |
| Vegetação | hash de posição e FastNoiseLite com seed fixa; exclusão do quintal; distribuição determinística | Manter decoração determinística; pontos de interesse e rotas artesanais; não confundir com geração procedural de mundo |
| Câmera/HUD | Camera2D filha de Kiro, offset (0,-42), suavização 7; CanvasLayer para HUD | Manter |
| Colisões/navegação | divisas, NavigationRegion2D e NavigationLink2D; docs/auditoria-colisoes.md | Reutilizar; conferir troncos, pontes e gargalos, não usar copa como sólido |
| Luz/clima | CanvasModulate; relogio_do_mundo.gd com fases, chuva e cheia; regiões VALE e MARGEM_LESTE | Perfis de bioma e subterrâneo necessários futuramente |
| Persistência | progresso.gd: áreas CASA/QUINTAL/TRILHA/MARGEM_LESTE, posição exterior, sentinela, Brasa, inventário, relógio | IDs novos devem ser acrescentados sem renumerar antigos; planejar estado por ID estável |
| Personagens | Kiro, Brasa e Bernathor em 128 px; scripts/brasa.gd, protagonista.gd | Usar escala efetiva no mundo como referência, não confundir célula com altura visível |
| Inventário | inventario.gd: 10 espaços Kiro e 30 baú; poção empilhável | Preservar comportamento atual; não aumentar capacidade |
| Testes | tests/tutorial.sh, tests/tutorial.gd, tests/colisoes.gd | Executar baseline e regressão antes do Épico 02 |

Riscos: rio atualmente definido por um único retângulo global; extensão exige representação de múltiplos cursos; limites da câmera dependem da união dos setores; regiões novas precisam de limites físicos e navegação; estado genérico de novos recursos/inimigos precisa ser projetado; perfis subterrâneos exigem separação de camada espacial (andar) e clima. Não há validação de desempenho ou execução nesta auditoria.

Diretriz vigente: reutilizar scenes/casa_de_kiro.tscn e scenes/arredores_de_kiro.tscn. Não criar outra casa de Kiro. São permitidos ajustes necessários de integração, caminhos, colisões, iluminação e navegação, preservando a identidade visual e funcionalidades existentes.
