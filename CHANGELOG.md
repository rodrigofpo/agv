# Changelog

Todas as alterações relevantes deste projeto serão documentadas neste arquivo.

## [0.2.0] - 2026-12-17

### Adicionado

- Plugin `app` para instalar, atualizar, consultar e remover o Antigravity App
  independentemente da IDE atual.
- Detecção do link oficial do App para Linux x64 e ARM64, incluindo a versão
  e o identificador da build. A atualização preserva versões iguais ou superiores.
- Testes de identificação da IDE legada e de gerenciamento de pacotes RPM e DEB.

### Alterado

- Os plugins `app` e `ide` compartilham as operações de RPM e DEB em
  `lib/packaging.sh`. Cada empacotamento usa um diretório temporário próprio.
- As ações sem produto, como `agv update` e `agv uninstall`, agora incluem o App.

### Corrigido

- `agv status ide` e `agv remove-legacy ide` verificam a versão e os arquivos
  do pacote `antigravity` para distinguir a IDE legada do App. Sem confirmação,
  a remoção preserva o pacote e o repositório.
- O empacotamento do App reconhece os executáveis internos `antigravity`
  e `antigravity-app`, mantendo o comando público `antigravity`.

## [0.1.0] - 2026-09-02

### Adicionado

- Gerenciamento da IDE Antigravity em distribuições RPM e DEB.
- Instalação, atualização, status e remoção da CLI `agy`.
- Instalação, atualização, status e remoção do SDK Python.
- Arquitetura extensível baseada em plugins shell.
- Instalador local em `~/.local/share/agv`.
