# Complemento do Épico 02

- Fonte PointLight2D reutilizável com perfis de lanterna, tocha, cristal, fungo e fogo azul, alcance, potência, modo noturno e opção de desligar fora da vista. A propriedade reaproveita o componente com as posições e textura originais.
- Registro de portais/andares com validação de proximidade, origem, destino registrado e posição de chegada. Não ativa cavernas nem altera salvamentos; integração do controlador de cenas, câmera, física e posição por andar continua necessária antes de abrir a primeira caverna.
- Captura periódica dos estados de entidades opt-in montadas, além da captura na desmontagem. IDs repetidos são ignorados após o primeiro por setor; baús legados mantêm seu próprio sistema.
- Painel F3 inclui posição global.
- Casos de teste adicionais para registro de portais e luz. Não executados.

## Limites e validação
O checkout local solicitado não existe neste ambiente, não há executável godot/godot4/godot-mono no PATH e git ls-remote falhou com DNS. O código foi editado pelo conector GitHub. Sem resultado de importação, execução, testes ou inspeção visual; não declarar o épico concluído. Continuam pendentes: controlador de transição jogável e save por andar, assets de transição gráfica, integração de entidades reais e luz de Brasa, inspeção das emendas e regressão. Não duplicar a casa existente.
