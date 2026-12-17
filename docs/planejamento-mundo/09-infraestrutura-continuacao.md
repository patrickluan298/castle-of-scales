# Continuação do Épico 02

Implementação estática: barreiras de carregamento em todas as passagens, espera exponencial limitada para novas tentativas, contadores de falhas, painel F3 e mistura espacial dos perfis ambientais ativos (chuva, luz e densidade). Contrato opt-in de persistência na montagem/desmontagem de setores: id_persistente(), estado_para_salvar(), restaurar_estado(dados). Entidades legadas não são migradas. Ainda não há setores subterrâneos ativos nem transição de andares jogável; o contrato atual de persistência do exterior usa andar zero. Não criar cenários vazios ou outra casa de Kiro.

Pendências: validar em execução barreiras, falhas, transições visuais e persistência; integrar entidades reais, completar controlador de andares e salvamento de posição por andar, iluminação reutilizável e arte de transição, medir desempenho. O painel não desenha colisões ou navegação. Não declarar o épico concluído.

Ambiente de edição não possui checkout local, Godot nem acesso de rede direto ao GitHub (falha DNS); edição via conector. Testes não executados. Para validar em Linux: git fetch origin; git switch desenvolvimento-mapas; git pull --ff-only; godot --headless --editor --import --path .; bash tests/tutorial.sh. Validar visualmente em janela separadamente.
