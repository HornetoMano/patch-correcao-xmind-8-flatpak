# patch de correção de cores Xmind 8 flatpak

Correção do bug gráfico de interface do **XMind 8** instalado como Flatpak (`net.xmind.XMind8`), no KDE Plasma/Wayland com o runtime atual do Freedesktop (25.08 / GTK2).

## O bug

- Os separadores da barra de ferramentas renderizavam como **blocos brancos altos** (retângulos brancos maiores que a barra) sobre a barra escura do XMind.
- O espaço entre os grupos de ferramentas esquerdo/direito ficava **branco**, quebrando a barra escura contínua.
- Abaixo da barra lateral direita aparecia um bloco cinza-claro deslocado.

### Antes

| Tela inicial | Mapa aberto |
|---|---|
| ![antes - tela inicial](assets/antes-bem-vindo.png) | ![antes - mapa](assets/antes-mapa.png) |

## Causa

Não é problema de GPU nem do tema GTK do sistema: trocar o tema GTK2 dentro do sandbox não alterava esses widgets — o XMind força as cores via CSS próprio (Eclipse e4). O tema CSS do XMind (bundle `org.xmind.cathy`, `css/default_gtk.css`) define o fundo da janela/trim como gradiente branco (`#ffffff → #e8e8e8`), pensado para o GTK2 antigo. No runtime atual, as barras que o XMind pinta de escuro em código destoam desse fundo branco, e os separadores herdam o fundo branco do trim.

## Correção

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

## Como aplicar

Feche o XMind e rode:

```bash
python3 xmind-ui-fix.py
```

O script:

1. Faz backup do jar original em `org.xmind.cathy.jar.orig-backup` (na pasta de dados do Flatpak);
2. Acrescenta as regras CSS acima em `css/default_gtk.css`, dentro do jar extraído em `~/.var/app/net.xmind.XMind8/data/.app/plugins/org.xmind.cathy_*.jar`;
3. Remove os arquivos de assinatura do jar (o Equinox aceita o bundle sem assinatura — carregamento confirmado sem erros) e limpa o cache OSGi.

É **idempotente**: se o reparo já estiver aplicado, não faz nada. Reabra o XMind para ver a interface corrigida.

> **Atenção:** atualizações do Flatpak podem reextrair o app e desfazer o reparo. Nesse caso, basta rodar o script de novo.

## Como reverter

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

## Ambiente do teste

- KDE Plasma (Wayland), KWin 6.8, tela 1920×1080, escala 1
- Flatpak `net.xmind.XMind8` R3.7.9.201912052356, runtime `org.freedesktop.Platform` 25.08
- XMind 8 é um app Eclipse/SWT (Java + GTK2) de 2019 rodando via XWayland

## Licença

MIT — veja [`LICENSE`](LICENSE). XMind é marca de seus respectivos donos; este é um patch não oficial feito por um usuário.
