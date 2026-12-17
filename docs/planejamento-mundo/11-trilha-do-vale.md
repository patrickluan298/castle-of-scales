# Épico 04 — Trilha do Vale

Reutiliza os setores cruzamento, pinhal e trilha, a missão da Sentinela e o encontro com Brasa. Não altera a casa existente, a Margem Leste, os limites dos setores, as regras de progressão nem os pontos de combate.

## Entrega
- VAL-001–005: extensão e cruzamento existentes preservados; direção oeste termina em limite existente, sinalizado; caminho leste e retorno norte mantidos.
- VAL-006: ramal sul artesanal de (834,2020) até a divisa (768,2368), futuro acesso à Floresta dos Sussurros. Ainda fechado fisicamente pela divisa existente, sem região vazia ativada.
- VAL-007: reutiliza atlas global de terra e calçamento; transição visual a conferir em execução.
- VAL-008: placas complementares para oeste, clareira e acesso sul; avisos de proximidade no HUD, sem sobrepor interações prioritárias.
- VAL-009–011: clareira centrada em (570,1870), com redução gradual de arbustos e trilha secundária em laço de retorno à rota principal. Vegetação determinística existente preservada.
- VAL-012: coleta inicial pendente; inventário atual aceita espada e poções, não introduzir itens incompatíveis. Entrega no épico 09.
- VAL-013: clareira e sinalização são novos pontos de interesse simples, sem interação de cura ou recompensa.
- VAL-014: missão e progressão existentes preservadas; regressão necessária.
- VAL-015: alinhamento geográfico preparado; abertura efetiva no épico 06 após construção de setor, portal, colisões e navegação.

## Validação
Testes de contrato adicionados à suíte infraestrutura_mapa: setor de origem da entrada, destino ainda inativo, clareira no pinhal, avisos e ausência de conexão aberta para floresta. Não executados; requer Godot e checkout local. Conferir visualmente caminhos, placas, sobreposição da vegetação e travessia de Kiro/Brasa; executar bash tests/tutorial.sh. Nenhum novo sprite foi produzido; reaproveitamento do atlas existente. Não declarar épico integralmente concluído até validação e integração das tarefas pendentes.
