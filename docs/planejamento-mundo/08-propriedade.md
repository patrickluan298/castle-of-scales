# Épico 03 — Casa de Kiro e arredores

Reutilizada a única casa existente (interior casa_de_kiro.tscn, exterior no setor quintal de mundo_exterior.tscn). Não se criou outra construção nem se alteraram sprites, dimensões, posições de baú/boneco, colisores ou navegação existentes.

## Entregas
- CAS-001–005: revisão estática da casa, escala, móveis, batente e interação de porta. Mantidos os recursos existentes; regressão em execução pendente.
- CAS-006–007: lareira animada e luz local desligadas durante o dia, ativadas no entardecer/noite, com intensidade gradual ao amanhecer/entardecer. A imagem estática pode conter iluminação pintada; não foram editados pixels de fundo ou paisagens das janelas.
- CAS-008–009: interação de descanso junto à cama quando Kiro está ferido. Recupera vida, sem gastar itens, conceder XP ou avançar o relógio. Só na casa; falha de salvamento não aplica cura. Decisão inicial de gameplay sujeita a balanceamento.
- CAS-010: baús existentes e capacidade original preservados.
- ARR-001–011: jardim, horta, cercas, calçamento global, vegetação, área de treino e objetos existentes revisados estaticamente e reaproveitados; sem redesenho desnecessário.
- ARR-012: nove fontes de luz sobre lanternas existentes da fachada/cercas, sem novos obstáculos. Luz desligada de dia; brilho pintado na textura original permanece, requer futura variante se desejado.
- ARR-013–014: caminho sul e conexão com cruzamento já existem em mapa_exterior.gd; preservados, incluindo requisito de treino e navegação do portão.
- ARR-015: navegação de Brasa mantida; validação em execução pendente.

## Testes
Caso propriedade adicionado a tests/tutorial.sh: lareira dia/noite, descanso, conservação de XP/inventário, saída, lanternas e presença de casa/baú/boneco. A suíte existente cobre portas, tutorial, mundo contínuo e colisões. Executar após importação do projeto no Godot. Não executado neste ambiente; não declarar aceite integral antes da regressão e revisão visual das posições das luzes.

## Próxima etapa
Épico 04 — Trilha do Vale. A casa existente segue como ponto inicial único; não duplicar a construção.
