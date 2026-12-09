# Atualizador do ZeusDraw para Windows

A partir do ZeusDraw 0.59.0.8, a edição instalada para Windows x64 procura versões no canal de releases deste repositório. Também é possível consultar pelo menu **Ajuda → Verificar atualizações**. O programa só baixa o instalador depois de o usuário escolher **Atualizar agora** e espera os desenhos estarem salvos antes de fechar e reiniciar.

## Código e publicação

- `zeusdraw-atualizador.patch` adiciona o atualizador sobre o código do ZeusDraw 0.59.0.7 (base vetorial 0.59.0, com a integração ZeusLaser/PNG já existente). Aplique na raiz desse código com `git apply zeusdraw-atualizador.patch`.
- `ZeusDraw-Laser.nsi` é o instalador dessa edição. O modo chamado pelo atualizador substitui apenas o editor, não os arquivos do ZeusLaser, associação, miniaturas ou preferências. Para futuras mudanças nesses componentes, revise e teste o modo de atualização ou distribua explícita e separadamente o instalador completo.
- Use a mesma versão de quatro números no código do atualizador, nos recursos do EXE, no NSIS e na tag `vN.N.N.N`. Teste o pacote antes de assinar.
- Rode `python assinar-atualizacao.py N.N.N.N ZeusDraw-ZeusLaser-PNG-Windows-x64.exe CAMINHO_CHAVE_PRIVADA_ED25519`. Guarde essa chave fora do repositório e dos instaladores. Ela é própria do ZeusDraw e diferente da chave do ZeusPhoto.
- Publique juntos: instalador completo, o código-fonte correspondente do ZeusLaser, `zeusdraw-update-v1.json` e `zeusdraw-update-v1.json.sig`. O atualizador exige a assinatura correspondente, versão superior, tamanho e resumo SHA-256 válidos. A assinatura do canal não é uma assinatura Authenticode do Windows.
