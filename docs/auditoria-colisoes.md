# Auditoria de colisões

Referências: `c52d76b` (áreas separadas) e `054c8b6` (exterior contínuo).
O raio de Kiro (13 px), o deslocamento do círculo (-5 px no eixo Y), a
camada 2, a máscara 5 e o movimento com `move_and_slide()` mantiveram
o mesmo comportamento. O recurso de forma passou a ser compartilhado com
Brasa. Não foi necessário inflar o círculo, mudar velocidades ou reverter
as divisas e o carregamento por setores.

| Caso | Causa | Correção |
| --- | --- | --- |
| Porta da casa, pelo alpendre | O sensor só detectava a interação. O contorno da fachada tinha um recuo no vão; não havia uma folha sólida. O avanço até o fundo do vão também foi reproduzido no commit anterior com um movimento físico direto. | Batente externo próprio, conectado aos limites da fachada. O sensor, a chegada na escada e a interação continuam separados do sólido. O batente interno existente foi mantido. |
| Contorno sul da Margem Leste | O rio terminava fisicamente em Y=720 na cena local. O mundo contínuo ampliou a área até Y=768 e retirou a antiga parede sul. Passou a existir espaço para contornar o rio. | Os segmentos físicos e o terreno usam a extensão da Margem Leste. O trecho sul termina na divisa, sem criar uma parede atravessando as margens. |
| Desvio pela água junto à ponte e acesso ao vau | As aberturas nas formas antigas eram mais largas do que as travessias desenhadas. | Os segmentos são construídos a partir dos limites da ponte e do vau. O bloqueio da cheia sobrepõe as duas pontas do vão, sem atingir a ponte. A faixa de navegação de Brasa fica dentro do corredor físico da ponte. |
| Portão e inscrição da Margem Leste | O portão desenhado e a inscrição tinham só sensores; a barreira de progressão do abrigo ficava na divisa. | Foram acrescentados sólidos nas bases dos postes e da inscrição, e uma folha que desativa a colisão quando aberta. A barreira de progressão do abrigo permanece independente. |

A revisão usa a área de contato com o chão, não a silhueta de toda a arte:
copa, telhado, sombra e vegetação ornamental não viram paredes. A suíte
confere os sólidos ativos das cenas, móveis, baú, boneco, ruína, cercas,
faixas do rio, travessia, passagens abertas e fechadas e amostras das
divisas dos sete setores. As sondagens usam o corpo físico de Kiro em até
oito direções e incluem casos de movimento sustentado e esquiva em jogo.
É uma cobertura por amostragem, não uma prova de todos os pontos do mapa.

Em Linux, após importar o projeto, execute `bash tests/tutorial.sh` para
rodar a suíte completa, incluindo a etapa de colisões. Para rodar apenas a
auditoria, a partir da raiz do repositório:

```sh
dados=$(mktemp -d)
XDG_DATA_HOME="$dados" CASTLE_TEST_DATA_HOME="$dados" \
  godot --headless --fixed-fps 60 --quit-after 1800 --script res://tests/colisoes.gd
```

A execução bem-sucedida imprime `PASS colisoes`. Os dados da auditoria
ficam isolados dos saves normais.
