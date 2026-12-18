# AGV - AntiGravity Version

`agv` instala, atualiza, consulta e remove quatro produtos do Google
Antigravity no Linux. O App e a IDE atual podem coexistir na mesma máquina.

| Produto | Identificador no AGV | Pacote ou comando |
| --- | --- | --- |
| Antigravity App | `app` | Pacote e comando `antigravity` |
| Antigravity IDE | `ide` | Pacote e comando `antigravity-ide` |
| Antigravity CLI | `cli` | Comando `agy` |
| Antigravity SDK para Python | `sdk` | Pacote PyPI `google-antigravity` |

## Instalação

Para instalar o AGV a partir do código-fonte, execute os comandos abaixo.

```bash
git clone https://github.com/rodrigofpo/agv.git
cd agv
./install.sh
```

Para instalar pelo pacote da versão 0.2.0, coloque o arquivo `.tar.gz` e o
respectivo `.sha256` no mesmo diretório. Confira a integridade do pacote
antes de extraí-lo.

```bash
sha256sum -c agv-0.2.0.tar.gz.sha256 &&
  tar -xzf agv-0.2.0.tar.gz &&
  cd agv-0.2.0 &&
  ./install.sh
```

O instalador copia o projeto para `~/.local/share/agv` e cria o comando
`~/.local/bin/agv`. Caso esse diretório não esteja no `PATH`, siga a orientação
exibida ao final da instalação.

Para atualizar da versão 0.1.0, execute o instalador da versão 0.2.0 com
o mesmo usuário. Confira se `agv version` mostra `agv 0.2.0` e se `agv list`
inclui `app`. A atualização do AGV não instala o Antigravity App automaticamente.

## Uso

| Comando | Descrição |
| --- | --- |
| `agv install <produto>` | Instala um produto |
| `agv update <produto>` | Atualiza um produto |
| `agv status [produto]` | Mostra o status de um produto ou de todos |
| `agv uninstall <produto>` | Desinstala um produto |
| `agv list` | Lista os produtos disponíveis |
| `agv help` | Mostra a ajuda |
| `agv version` | Mostra a versão do AGV |
| `agv remove-legacy ide` | Remove a IDE legada e seu repositório após confirmar a identificação |

**Atenção:** sem o identificador do produto, a ação se aplica a todos os
plugins que a implementam. Use `agv status` para consultar todos os produtos.
Use `agv uninstall app` para remover somente o App. Executar `agv uninstall`
sem argumentos tenta remover todos os produtos.

### Antigravity App e IDE

Para instalar o App e conferir se os dois produtos estão presentes, execute
os comandos abaixo.

```bash
agv install app
agv status app
agv status ide
```

Abra o App com `antigravity` e a IDE com `antigravity-ide`. Para gerenciar
a IDE separadamente, use `agv install ide` e `agv update ide`.

O comando `agv update app` instala o App se ele estiver ausente. Caso já
esteja instalado, só atualiza para uma versão superior. O AGV obtém o link
completo da [página oficial de downloads](https://antigravity.google/download/?os=linux)
para x64 ou ARM64. O link inclui o número da build, mas a comparação usa
apenas a versão do produto. Uma mudança apenas na build não força reinstalação.
Se o link não for encontrado, a operação é interrompida.

O AGV gera pacotes RPM ou DEB localmente e usa `dnf` ou `apt-get` para
instalá-los. A instalação e a remoção podem solicitar `sudo`. O comando
`agv status app` consulta os dados locais sem baixar arquivos.

### IDE legada

O Antigravity App e a IDE legada usam o mesmo nome de pacote, `antigravity`.
Se o AGV encontrar uma instalação ambígua, ele bloqueia a instalação,
atualização e remoção do App. Consulte `agv status ide` antes de prosseguir.

O comando `agv remove-legacy ide` só remove o pacote e o repositório antigo
quando identifica uma versão 1.x instalada com o arquivo
`antigravity/resources/app/product.json` e sem `resources/app.asar`.
Se o pacote estiver ausente ou a identificação for inconclusiva, o comando
preserva também os arquivos do repositório.

### CLI e SDK

Use `agv install cli` para instalar o comando `agy` e `agv update cli` para
atualizá-lo. Para o SDK, use `agv install sdk` e `agv status sdk`.

O SDK é instalado com `pip install --user`, sem virtualenv, para manter o fluxo
simples. Quem preferir isolamento pode instalar e gerenciar
`google-antigravity` manualmente com `pip` dentro de um virtualenv ativado. Para
usar o SDK, também é necessário definir a variável `GEMINI_API_KEY`.

## Arquitetura de plugins

Os plugins `app` e `ide` compartilham as funções de consulta, empacotamento,
instalação e remoção de RPM e DEB em [lib/packaging.sh](lib/packaging.sh).
Cada plugin identifica seu produto e seleciona o download correspondente.

Cada arquivo `plugins/<produto>.sh` registra seu produto com `register_plugin`.

```bash
register_plugin exemplo "Descrição do produto"
```

O contrato padrão é composto por quatro funções:

```bash
exemplo_install
exemplo_update
exemplo_status
exemplo_uninstall
```

O entrypoint monta dinamicamente o nome da função a partir do produto e da
ação. Uma ação sem produto é executada em todos os plugins que a implementam.
Verbos adicionais também são permitidos: hífens na linha de comando são
convertidos em sublinhados no nome da função, portanto `remove-legacy` resolve
`<produto>_remove_legacy`.

## Como escrever um plugin novo

1. Crie `plugins/<nome>.sh`.
2. Chame `register_plugin <nome> "<descrição>"` no topo do arquivo.
3. Implemente `<nome>_install`, `<nome>_update`, `<nome>_status` e
   `<nome>_uninstall`.
4. Valide a sintaxe com `bash -n plugins/<nome>.sh`.
5. Teste o registro e o status com `agv status <nome>`.

Funções auxiliares específicas do plugin devem usar um prefixo próprio, como
`_nome_`, para evitar colisões com outros plugins.

## Créditos

Os plugins `app` e `ide` usam o projeto
[packaged-gravity](https://github.com/vittico/packaged-gravity), distribuído sob
a licença MIT, para gerar pacotes RPM e DEB.

## Licença

Distribuído sob a licença MIT. Consulte [LICENSE](LICENSE).
