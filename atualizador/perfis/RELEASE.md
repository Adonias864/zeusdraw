Atualização oficial separada do plugin ZeusLaser compatível com o ZeusDraw 0.59.0.8. Não substitui o editor nem o canal de atualização assinado.

- Na abertura do PNG vindo do ZeusDraw, escolhe Mesa plana ou Rolete.
- Somente dois botões, sem campos de edição. Os valores fixos de $101 são 80 (mesa) e 57,866 (rolete), calibrados para a máquina de Adonias. Não são universais.
- Só modifica $101 com GRBL conectado, parado, sem potência de laser informada e após conferir o valor anterior. Verifica por leitura se a controladora aceitou.
- Não inicia gravação automaticamente. Se a configuração não for confirmada, impede movimentação e gravação.
- Instalação: extraia o ZIP inteiro, feche os programas e execute Atualizar.cmd. A versão anterior é guardada; Restaurar.cmd permite voltar.
- Compilado em Windows; sete verificações automatizadas com comunicação GRBL simulada, sem máquina física. Antes de gravar, confirme a configuração do seu equipamento, desligue fisicamente a emissão do laser, teste a distância e redefina a origem.
- Código-fonte correspondente disponível sob GPLv3 ou posterior no arquivo de código-fonte.
