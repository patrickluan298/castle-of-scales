# Geografia e escala (PLN-006–009)

Coordenadas globais em pixels Godot: +X leste, +Y sul. Base de 32 px por tile e 256 px por página visual (8×8); setor lógico tem tamanho variável. Preservar escala atual e medir deslocamento real em jogo; não fixar quilometragem fictícia. Limites existentes, intervalos semiabertos, extraídos de mapa_exterior.gd:

| Setor | X inicial–final | Y inicial–final |
|---|---|---|
| quintal existente | 0–1536 | 0–1024 |
| cruzamento | -512–2304 | 1024–1536 |
| pinhal | 0–1536 | 1536–2368 |
| trilha | 1536–2816 | 1536–2368 |
| margem | 2304–3488 | 768–1536 |
| abrigo | 2304–3488 | 384–768 |
| caminho_do_abrigo | 1536–2304 | 384–1024 |

Nota: cruzamento em (768,1290); saída do quintal em (768,1024). Preservar as nove passagens, incluindo regras treino, sentinela e abrigo. Não abrir atalhos que contornem progressão.

## Reserva conceitual para expansão (não implementada)
Retângulos predominantemente alinhados em 256 px (entrada inicia na divisa existente de 2368), sem sobrepor setores atuais. Revisados com as 11 referências e aprovados conceitualmente pelo responsável em 17/12/2026. Escala confirmada pelo responsável; testes independentes continuam pendentes.
| Setor candidato | X inicial–final | Y inicial–final | Conexão proposta |
|---|---|---|---|
| entrada da floresta | 0–1536 | 2368–3072 | pinhal, ponto (768,2368) |
| bosque exterior | 0–1536 | 3072–4096 | entrada |
| coração/rio | 0–1536 | 4096–5120 | bosque |
| ruínas | -1024–0 | 4096–5120 | coração |
| árvore ancestral/lago | 1536–2560 | 4096–5120 | coração |
| floresta profunda | 0–1536 | 5120–6144 | coração |
| pântano opcional | -1024–0 | 5120–6144 | ruínas e floresta profunda |
| montanhas | 0–1536 | 6144–7168 | floresta profunda |

A reserva inicial tem 1536 px de largura no eixo principal; é reserva conceitual aprovada, com medidas finais de level design ajustáveis. O Y=2368 já é divisa existente e não precisa ser deslocado. Manter passagens comuns entre regiões adjacentes e desenhar polígonos de caminhada; retângulos são limites técnicos, não paredes visuais. Rota alternativa Margem Leste → floresta somente após avaliar topologia e regras atuais.

```mermaid
graph TD
  Q[Casa e quintal existentes] --> X[Cruzamento]
  X --> P[Pinhal]
  X --> T[Trilha do Vale]
  X --> M[Margem Leste]
  P --> E[Entrada da floresta]
  E --> B[Bosque exterior]
  B --> C[Coração e rio]
  C --> R[Ruínas]
  C --> A[Árvore ancestral e lago]
  C --> F[Floresta profunda]
  R -. opcional .-> W[Pântano]
  W -.-> F
  F --> N[Montanhas]
  N --> S[Cavernas superiores]
  S --> K[Cristais]
  S --> I[Minas]
  K --> D[Cavernas profundas]
  I --> U[Cavernas inundadas]
  U --> D
  D --> H[Santuário]
  H --> J[Câmara do chefe]
```

Cavernas: espaço separado por identificador de andar (proposta -1 superiores/cristais/minas; -2 inundadas/profundas; -3 santuário/chefe). Cada entrada associa ID de passagem, posição de chegada, orientação e retorno; não adicionar coordenadas subterrâneas ao retângulo exterior. Definir dimensões após protótipo de câmaras e referências. Continuidade de túneis em cada andar; mudança de andar pode usar transição curta. Planejar rotas alternativas com retorno seguro.

## Marcos geográficos derivados das referências
- Entrada: portal fortificado original (REF-008) após a divisa sul do pinhal; reutilizar o quintal existente e preservar regras atuais.
- Coração/ rio: ponte de pedra (REF-004) como travessia principal, com retorno seguro. Curso do rio a definir no level design.
- Ruínas: santuário com arcos (REF-003) e torre circular (REF-007), em clareiras distintas dentro da reserva oeste.
- Árvore ancestral: abertura e acesso frontal (REF-001/010), com ramificações ao redor; possível passagem opcional.
- Pântano opcional: ponte de madeira e povoado abandonado (REF-002/005), em reserva sudoeste, sem substituir rota principal.
- Floresta profunda: trilhas sob copas (REF-009), conectadas ao paredão e à entrada da caverna (REF-011).
- Subterrâneo: corredor construído (REF-006) em ruínas/santuário; cavernas naturais, cristais e minas continuam propostas não ilustradas diretamente.
