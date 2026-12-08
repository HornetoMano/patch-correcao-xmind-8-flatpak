# patch de correção xmind 8 flatpak

Correções para o **XMind 8** instalado como Flatpak (`net.xmind.XMind8`), no KDE Plasma/Wayland com o runtime atual do Freedesktop (25.08 / GTK2). São duas correções independentes:

1. **Correção 1 — cores da interface** (toolbar com blocos brancos): `xmind-ui-fix.py`
2. **Correção 2 — abrir `.xmind` direto** (duplo-clique): `instalar-abertura-xmind.sh`

## ⬇ INSTALADOR GERAL (`.run`) — comece por aqui

> **Este é o instalador único/geral com as DUAS correções embutidas.**
> Baixe o arquivo **`.run`** (na release mais recente) e execute — não é
> preciso rodar os scripts separados.

```
patch-correcao-xmind-8-flatpak-INSTALADOR-GERAL.run
```

Com o XMind **fechado**:

```bash
chmod +x patch-correcao-xmind-8-flatpak-INSTALADOR-GERAL.run
./patch-correcao-xmind-8-flatpak-INSTALADOR-GERAL.run
```

O instalador geral aplica, nesta ordem: **[1/2]** correção de cores → **[2/2]** abertura direta de `.xmind`. Opções úteis:

| Opção | Efeito |
|---|---|
| *(sem opções)* | Aplica **ambas** as correções |
| `--so-cores` | Apenas a correção 1 (cores) |
| `--so-abertura` | Apenas a correção 2 (duplo-clique) |
| `--reverter` | Desfaz as duas correções (restaura o backup) |
| `--simular` | Mostra o que seria feito, sem alterar nada |
| `--fechar-xmind` | Fecha o XMind se estiver aberto |
| `--help` / `--versao` | Ajuda / versão do instalador geral |

Ambos os mods atuam apenas no nível do usuário (dados do app em `~/.var/app/net.xmind.XMind8/` e arquivos em `~/.local/share/`), são idempotentes/reexecutáveis após atualizações do Flatpak e têm reversão documentada em cada seção abaixo. Os scripts individuais (`xmind-ui-fix.py` e `instalar-abertura-xmind.sh`) continuam no repositório somente como os **componentes embutidos** do instalador geral / uso avançado.

---

## Correção 1 — cores da interface

### O bug

- Os separadores da barra de ferramentas renderizavam como **blocos brancos altos** (retângulos brancos maiores que a barra) sobre a barra escura do XMind.
- O espaço entre os grupos de ferramentas esquerdo/direito ficava **branco**, quebrando a barra escura contínua.
- Abaixo da barra lateral direita aparecia um bloco cinza-claro deslocado.

### Antes

| Tela inicial | Mapa aberto |
|---|---|
| ![antes - tela inicial](assets/antes-bem-vindo.png) | ![antes - mapa](assets/antes-mapa.png) |

### Causa

Não é problema de GPU nem do tema GTK do sistema: trocar o tema GTK2 dentro do sandbox não alterava esses widgets — o XMind força as cores via CSS próprio (Eclipse e4). O tema CSS do XMind (bundle `org.xmind.cathy`, `css/default_gtk.css`) define o fundo da janela/trim como gradiente branco (`#ffffff → #e8e8e8`), pensado para o GTK2 antigo. No runtime atual, as barras que o XMind pinta de escuro em código destoam desse fundo branco, e os separadores herdam o fundo branco do trim.

### Correção

Regras acrescentadas ao final de `css/default_gtk.css` (dentro do jar do bundle `org.xmind.cathy`, nos dados do usuário — nada no sistema):

```css
Shell.MTrimmedWindow { background-color:#33393b; }
.MTrimmedWindow       { background-color:#33393b; }
.MTrimBar             { background-color:#33393b; }
ToolBar               { background-color:#33393b; }
#org-eclipse-ui-trim-status, #org-eclipse-ui-trim-status * { color:#ffffff; }
```

O texto da barra de status vai para branco para continuar legível sobre o trim agora escuro. O diff completo está em [`patches/xmind8-cathy-default_gtk.css.patch`](patches/xmind8-cathy-default_gtk.css.patch).

### Depois

| Tela inicial | Mapa aberto |
|---|---|
| ![depois - tela inicial](assets/depois-bem-vindo.png) | ![depois - mapa](assets/depois-mapa.png) |

O visual original do XMind é preservado (canvas branco, abas e painéis do tema cathy); muda apenas o trim/toolbar, que passa a ser escuro contínuo `#33393b` como as barras que o próprio XMind pinta.

### Como aplicar

Feche o XMind e rode o **instalador geral** (recomendado):

```bash
./patch-correcao-xmind-8-flatpak-INSTALADOR-GERAL.run --so-cores
# ou, isoladamente, o componente embutido:
python3 xmind-ui-fix.py
```

O script:

1. Faz backup do jar original em `org.xmind.cathy.jar.orig-backup` (na pasta de dados do Flatpak);
2. Acrescenta as regras CSS acima em `css/default_gtk.css`, dentro do jar extraído em `~/.var/app/net.xmind.XMind8/data/.app/plugins/org.xmind.cathy_*.jar`;
3. Remove os arquivos de assinatura do jar (o Equinox aceita o bundle sem assinatura — carregamento confirmado sem erros) e limpa o cache OSGi.

É **idempotente**: se o reparo já estiver aplicado, não faz nada. Reabra o XMind para ver a interface corrigida.

> **Atenção:** atualizações do Flatpak podem reextrair o app e desfazer o reparo. Nesse caso, basta rodar o script de novo.

### Como reverter

1. Feche o XMind;
2. Restaure o backup:
   ```bash
   cp ~/.var/app/net.xmind.XMind8/data/org.xmind.cathy.jar.orig-backup \
      ~/.var/app/net.xmind.XMind8/data/.app/plugins/org.xmind.cathy_*.jar
   ```
3. Limpe o cache OSGi:
   ```bash
   rm -rf ~/.var/app/net.xmind.XMind8/data/.app/configuration/org.eclipse.osgi
   ```

Detalhes completos em [`INFO-xmind8-ui-fix.txt`](INFO-xmind8-ui-fix.txt).

---

## Correção 2 — abrir `.xmind` direto (duplo-clique)

Duplo-clique num arquivo `.xmind` não abria o arquivo no XMind 8 por três causas:

1. o `.desktop` exportado pelo Flatpak declara apenas `MimeType=x-scheme-handler/xmind;` (nenhum tipo `.xmind`);
2. o sistema não tinha tipo MIME para `.xmind` (o arquivo era detectado como `application/zip` genérico);
3. o launcher oficial `/app/bin/XMind` termina com `exec ./XMind` **sem `"$@"`**, descartando qualquer arquivo passado por argumento (o XMind ligava na tela inicial ignorando o arquivo).

| Antes: arquivo passado é ignorado | Depois: abre direto (Documentos) | Depois: abre direto (pCloudDrive) |
|---|---|---|
| ![antes - arquivo ignorado](assets/antes-abrir-xmind-ignorado.png) | ![depois - abre de Documentos](assets/depois-abrir-xmind-documents.png) | ![depois - abre do pCloudDrive](assets/depois-abrir-xmind-pcloud.png) |

### Como instalar

Pelo **instalador geral** (recomendado):

```bash
./patch-correcao-xmind-8-flatpak-INSTALADOR-GERAL.run --so-abertura
# ou, isoladamente, o componente embutido:
./instalar-abertura-xmind.sh
```

O script cria (nível do usuário, nada no sistema):

1. **Wrapper** `~/.var/app/net.xmind.XMind8/data/xmind-open.sh` — igual ao launcher oficial, mas termina com `exec ./XMind "$@"`;
2. **Entrada `.desktop` de usuário** `~/.local/share/applications/net.xmind.XMind8.desktop` (precedência sobre a do Flatpak) com `Exec` via wrapper + `--file-forwarding` (`@@ %F @@`) e `MimeType=application/vnd.xmind.workbook;x-scheme-handler/xmind;` — o document portal alcança arquivos fora dos diretórios permitidos ao sandbox (ex.: `~/pCloudDrive`);
3. **Tipo MIME** `~/.local/share/mime/packages/net.xmind.XMind8.xml` — `application/vnd.xmind.workbook` com glob `*.xmind`;
4. atualiza os bancos (`update-desktop-database`/`update-mime-database`) e define o XMind 8 como aplicativo padrão.

Testado com `gio open` (equivalente ao duplo-clique): arquivo em Documentos (caminho com espaço e acento) e arquivo no pCloudDrive (fora do sandbox) abriram direto; abrir o app pelo ícone continua mostrando a tela inicial normalmente.

> **Limitação conhecida (upstream):** com o XMind já aberto, duplo-clique num segundo `.xmind` não abre nova aba — a instância única do Eclipse 4.5/XMind encerra o segundo processo sem repassar o arquivo (testado inclusive com `-reuseWorkspace`, que só abre uma segunda janela vazia compartilhando o mesmo workspace). Com o XMind aberto, use *Arquivo → Abrir*. O duplo-clique funciona com o XMind fechado (caso principal).

### Como reverter

```bash
rm ~/.var/app/net.xmind.XMind8/data/xmind-open.sh \
   ~/.local/share/applications/net.xmind.XMind8.desktop \
   ~/.local/share/mime/packages/net.xmind.XMind8.xml
update-desktop-database ~/.local/share/applications
update-mime-database ~/.local/share/mime
# e remover as linhas application/vnd.xmind.workbook=... e x-scheme-handler/xmind=...
# de ~/.config/mimeapps.list
```

Detalhes completos em [`INFO-xmind8-abrir-arquivos.txt`](INFO-xmind8-abrir-arquivos.txt).

---

## Ambiente do teste

- KDE Plasma (Wayland), KWin 6.8, tela 1920×1080, escala 1
- Flatpak `net.xmind.XMind8` R3.7.9.201912052356, runtime `org.freedesktop.Platform` 25.08
- XMind 8 é um app Eclipse/SWT (Java + GTK2) de 2019 rodando via XWayland

## Histórico de releases

- **v1.3.0** — instalador geral `.run` reunindo as duas correções (cores + abertura direta de `.xmind`) em arquivo único auto-contido.
- **v1.2.0** — repositório reunido sob o nome *patch de correção xmind 8 flatpak* (renomeado de *patch de correção de cores xmind 8 flatpak*), com as duas correções.
- **v1.1.0** — correção 2: abrir `.xmind` direto (duplo-clique).
- **v1.0.0** — correção 1: cores da interface (blocos brancos da toolbar).

## Licença

MIT — veja [`LICENSE`](LICENSE). XMind é marca de seus respectivos donos; este é um patch não oficial feito por um usuário.
