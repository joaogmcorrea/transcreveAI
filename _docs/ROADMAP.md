# Roadmap — TranscreveAI

> **Para Agentes de IA:** Lista ordenada dos marcos do projeto. Ao concluir um marco, marque-o, registre a versão no `CHANGELOG.md` e atualize o "Status Atual" do `CONTEXTO.md`. A referência visual de todos os marcos de UI é o mockup aprovado (página "Menu bar" do canvas "TranscreveAI Mockup").

## v0.2.0 — Prova de velocidade
- [x] Teste comparando Apple Speech, Parakeet v3, Whisper Large v3 Turbo e Whisper Large v3 com áudios reais em pt-BR (`_testes/audios/`), via `_testes/benchmark/rodar.sh`.
- [x] Medir o tempo (× tempo real) de cada motor. Resultado na Sessão 2 da `MEMORIA.md`.
- [x] Aprovar o motor padrão e a lista final de modelos: Parakeet v3 (Automático), Apple Speech (reserva, sem download) e Whisper Large v3 Turbo (qualidade).

## v0.3.0 — Esqueleto do app de menu bar
- [x] Projeto Xcode (macOS 26+) em `files/`, com ícone template na barra (`NSStatusItem`) e painel embaixo dele. Não usa o `MenuBarExtra`, porque ele não deixa soltar arquivos no ícone.
- [x] Área de arrastar no painel e arrastar direto sobre o ícone da barra (os dois testados pelo owner; o ícone em 10/11/2026, na v0.4.0).
- [x] Abrir o painel sozinho ao arrastar um áudio em qualquer app, e menu do botão direito no ícone.
- [x] Atualizações pelo Sparkle 2 com a mesma lógica do Cutline (`_dev/distribuir.sh`, appcast por versão, chave EdDSA em `_privado/`).
- [x] Publicar a primeira release (v0.3.0), para que os apps instalados passem a receber atualizações.

## v0.4.0 — Pipeline de áudio e transcrição
- [x] Decodificação com AVFoundation + FFmpeg embutido (qualquer formato).
- [x] Transcrição com Parakeet v3 (FluidAudio), com progresso no painel e prévia ao vivo. Na primeira execução, usar o Apple Speech enquanto o Parakeet baixa e compila.
- [x] Progresso no ícone quando o painel está fechado, ✓ e bolinha vermelha de "não visto", e som ao terminar.

## v0.5.0 — Texto ao vivo, botão direito do Finder e fila (pedido do owner, 18/11/2026)
*(O número 0.5.0 foi escolha do owner; os marcos de baixo andaram uma casa.)*
- [x] Transcrição aos pedaços: o texto aparece enquanto o resto é transcrito; clicar copia o que já saiu.
- [x] Botão direito do Finder: Copiar o texto ou Exportar como .txt, sem abrir o painel.
- [x] Fila de vários áudios.
- [x] Teste à mão do owner: o item do botão direito aparece e funciona (18/11/2026).
- [ ] Ainda sem teste à mão: dentro do Dropbox e com vários arquivos.

## v0.6.0 — Ajustes novos, .txt com tempo e legendas .srt (pedido do owner, 21/12/2026)
*(O número 0.6.0 foi escolha do owner; os marcos de baixo andaram uma casa.)*
- [x] Janela de Ajustes no desenho dos Ajustes do Cutline (abas Geral, Transcrição, Histórico).
- [x] `.txt` do Finder com o tempo de cada parágrafo.
- [x] "Exportar como .srt" no Finder, com legendas pelo tempo de cada palavra.
- [x] O painel só abre ao arrastar quando o áudio chega perto da barra de menus (lançado na v0.5.1).
- [ ] Ainda sem teste à mão: a janela de Ajustes nova e o .srt pelo Finder.

## v0.7.0 — Resultado e exportação
- [ ] Lista de trechos clicável (copia o trecho). ~~"Copiar tudo"~~ feito na v0.4; *(11/11/2026)* o botão saiu: clicar no texto copia tudo, com o aviso "Copiado" por 2 s (lançado na v0.4.1, 14/11/2026, junto com o app em inglês, português e espanhol e o site).
- [ ] Exportar `.txt` e `.md` (⌘E / ⇧⌘E). *(17/11/2026: o `.txt` já sai pelo botão direito do Finder, `Export/Exportacao.swift`; falta no painel e o `.md`.)*
- [x] Histórico local e lista de recentes no painel (adiantado na v0.4, pedido do owner), com busca e Ajustes para guardar ou limpar.

## v0.8.0 — Modelos e modo Automático
- [ ] Seletor de modelo e de idioma.
- [ ] Download do Whisper Large v3 Turbo (WhisperKit) sob demanda, uma única vez.
- [ ] Benchmark local e modo "Automático" (mais rápido instalado) como padrão.

## v0.9.0 — Fluxo sem abrir o painel
- [ ] Notificação ao terminar. ~~"Copiar ao terminar" (ligado por padrão)~~ feito na v0.4.
- [x] Menu "…": Copiar ao terminar, Abrir ao iniciar o Mac, Ajustes, Sair (v0.3; Som ao terminar e Abrir ao arrastar na v0.4).

## v0.10.0 — Anel de ações
- [ ] Atalho global ⌥ Espaço (segurar e soltar), com pedido de permissão de Acessibilidade.
- [ ] Ações: transcrever seleção do Finder, abrir arquivo, copiar última, colar no app, exportar `.md`, exportar `.txt`. Soltar um áudio no centro do anel transcreve.

## v1.0.0 — Polimento
- [ ] Ícone do app, estados de erro, testes com áudios longos e variados.
- [ ] Revisão final de velocidade e de UI contra o mockup.
- [ ] Repetir o benchmark com áudio longo (30 min ou mais) e `referencia.txt` para medir a qualidade real (WER).
