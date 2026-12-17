# Geografia e escala (PLN-006–009)

Coordenadas globais em pixels Godot: +X leste, +Y sul. Base de 32 px por tile e 256 px por página visual (8×8); setor lógico tem tamanho variável. Preservar escala atual e medir deslocamento real em jogo; não fixar quilometragem fictícia. Limites existentes, intervalos semiabertos, extraídos de mapa_exterior.gd:

| Setor | X inicial–final | Y inicial–final |
|---|---|---|
| quintal (intocável) | 0–1536 | 0–1024 |
| cruzamento | -512–2304 | 1024–1536 |
| pinhal | 0–1536 | 1536–2368 |
| trilha | 1536–2816 | 1536–2368 |
| margem | 2304–3488 | 768–1536 |
| abrigo | 2304–3488 | 384–768 |
| caminho_do_abrigo | 1536–2304 | 384–1024 |

Nota: cruzamento em (768,1290); saída do quintal em (768,1024). Preservar as nove passagens, incluindo regras treino, sentinela e abrigo. Não abrir atalhos que contornem progressão.

## Reserva conceitual para expansão (não implementada)
Retângulos alinhados em 256 px, sem sobrepor setores atuais. Sujeitos a validação das referências.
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

A reserva inicial tem 1536 px de largura no eixo principal; é orçamento de level design, não medida aprovada. O Y=2368 já é divisa existente e não precisa ser deslocado. Manter passagens comuns entre regiões adjacentes e desenhar polígonos de caminhada; retângulos são limites técnicos, não paredes visuais. Rota alternativa Margem Leste → floresta somente após avaliar topologia e regras atuais.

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
