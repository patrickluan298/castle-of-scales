# Épico 02 — Infraestrutura (primeira implementação)

A casa e o quintal de Kiro, suas cenas e arte, mantêm-se intactos. Nenhum setor novo está ativo: a expansão jogável e os assets são entregas regionais posteriores. A arquitetura de superfície existente foi mantida.

| ID | Entrega | Situação |
|---|---|---|
| INF-001–004 | coordenadas, registro, tile 32, página 256, setor variável | mantido e centralizado |
| INF-005–007 | índice espacial por andar; streaming e cache existentes preservados | implementado; teste pendente |
| INF-008–011 | TileMapLayer global, cantos globais, sprites sem recorte e múltiplos cursos retangulares | base existente preservada e água generalizada; validação visual pendente |
| INF-012–013 | câmera e Y-sort existentes | preservados; sem mudança visual |
| INF-014–015 | colisão por setor mantida; links só ativos quando ambos os setores estão montados | implementação parcial; barreira de contingência para falha de carga ainda necessária |
| INF-016 | save v9 com estado por andar/setor/objeto, cópia profunda, validação e migração | API implementada; integrar entidades futuras |
| INF-017 | reservas geográficas e índice por andar | base implementada; ativação e transições futuras |
| INF-018–019 | perfis de iluminação, chuva e vegetação | API de dados implementada; aplicar por bioma e luz localizada ao construir regiões |
| INF-020 | diagnóstico de setores, solicitações, cache, páginas, FPS e memória | API implementada; interface visual futura |

## Contratos
- `Infra.RESERVAS` não integra `Mapa.SETORES`: não abre áreas vazias. Ativação posterior exige caminho, passagem, colisões, navegação e conteúdo.
- `Infra.consultar(vista, andar)` retorna setores que intersectam a vista; células negativas usam floor; andar 0 é superfície. Índice não cria cenas subterrâneas.
- `Mapa.CURSOS_DE_AGUA` mantém a geometria existente. Cursos naturais sinuosos por polilinhas, travessias e colisões precisam de implementação regional; o novo contrato aceita retângulos adicionais.
- `Progresso.registrar_estado_do_objeto(andar, setor, objeto, estado, persistir)` registra dados serializáveis. Use IDs imutáveis, não NodePaths; para lote, persistir=false e chamar salvar. Estado permanece em memória se salvar falhar, permitindo retry. Baús e sentinela existentes não foram migrados para a API.
- `mundo.diagnostico()` devolve métricas sem alterar HUD. `Infra.perfil` e `Infra.luz` são contratos para integração futura, sem modificar ciclo atual.
- Não confundir carregamento de páginas visuais com carregamento de cenas lógicas. Na implementação regional, reutilizar a cena do quintal e da casa existentes. Ajustes necessários são permitidos; não criar outra casa de Kiro.

## Testes
`bash tests/tutorial.sh` inclui nova suíte infraestrutura_mapa: índice comparado à busca exaustiva, coordenadas negativas, separação de andares, reservas sem sobreposição, perfis, água, persistência, isolamento de IDs e migração v8. A suíte anterior permanece. Executar em Linux com Godot após importação.

Não foi possível executar Godot no ambiente de edição; sem resultado de regressão ou benchmark. Antes de considerar o épico concluído, executar suíte completa, atravessar divisas em todas as direções, verificar casa/quintal, validar navegação do Brasa e medir FPS/memória. Perfis ativos, transições subterrâneas, iluminação localizada, persistência automática de entidades e robustez de falha de carregamento permanecem pendentes. Não declarar INF-001–020 integralmente concluídos.
