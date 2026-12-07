# Gera, a partir de js/dados.js:
#   - uma página por produto com preço (produto-<slug>.html), com dados estruturados schema.org/Product
#   - uma página por tamanho de amigurumi (produto-amigu-*.html), com exemplos da galeria
#   - sitemap.xml
#   - merchant/produtos.xml (feed do Google Merchant Center, só os itens da lista $MERCHANT)
# Rode de novo sempre que mudar produtos/preços em js/dados.js:
#   botão direito > Executar com o PowerShell   (ou: powershell -File ferramentas\gerar-seo.ps1)

$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
$SITE = "https://amiguotaku.com.br/"
$LOJA = "https://amiguotaku.sumupstore.com/product/"
$HOJE = (Get-Date).ToString("yyyy-MM-dd")
$utf8 = New-Object System.Text.UTF8Encoding($false)

# Produtos enviados ao Google Merchant Center (ids de js/dados.js).
# Não inclua peças de personagem licenciado.
$MERCHANT = @(
  "torre-observador", "torre-monge", "deckbox-energias", "dragao-articulado",
  "case-d20", "case-classes", "torre-de-dados", "torre-dragao", "case-grimorio", "case-retangular",
  "torre-dragao-verde-caveira", "torre-dragao-verde", "torre-arvore", "torre-caveira", "torre-calice",
  "torre-espiral", "torre-escadaria-branca", "torre-castelo-negro", "torre-sombria",
  "torre-monolito-gotico", "d20-gigante", "trex-articulado"
)
# Fora do feed de propósito: deckbox-pokebola, deckbox-bandeja (D&D), bandeja-de-dados (arte D&D) e esqueleto-minecraft usam marcas de terceiros;
# kit-de-dados não é fabricado pela Amiguotaku.
# Títulos e descrições só do feed, sem marcas de terceiros (o site continua com os nomes normais)
$TORRE = "Torre de Dados para RPG em Impressão 3D - Modelo "
$TITULO_FEED = @{
  "torre-observador" = "Torre de Dados para RPG em Impressão 3D - Modelo Criatura de Olhos | Amiguotaku"
  "torre-monge" = "Torre de Dados para RPG em Impressão 3D - Modelo Sábio Encapuzado | Amiguotaku"
  "deckbox-energias" = "Deck Box para Cartas TCG em Impressão 3D | Amiguotaku"
  "dragao-articulado" = "Dragão Articulado de Três Cabeças em Impressão 3D | Amiguotaku"
  "case-d20" = "Case Magnética em Formato de D20 para Dados de RPG - Impressão 3D | Amiguotaku"
  "case-classes" = "Case para 7 Dados de RPG com Classe do Personagem - Impressão 3D | Amiguotaku"
  "torre-de-dados" = $TORRE + "Medieval | Amiguotaku"
  "torre-dragao" = $TORRE + "Fortaleza do Dragão | Amiguotaku"
  "case-grimorio" = "Case para Dados de RPG em Formato de Grimório com Torre - Impressão 3D | Amiguotaku"
  "case-retangular" = "Estojo Retangular para Dados de RPG - Impressão 3D | Amiguotaku"
  "torre-dragao-verde-caveira" = $TORRE + "Dragão com Caveira | Amiguotaku"
  "torre-dragao-verde" = $TORRE + "Dragão | Amiguotaku"
  "torre-arvore" = $TORRE + "Árvore Antiga | Amiguotaku"
  "torre-caveira" = $TORRE + "Crânio | Amiguotaku"
  "torre-calice" = $TORRE + "Cálice do Paladino | Amiguotaku"
  "torre-espiral" = $TORRE + "Escada Espiral | Amiguotaku"
  "torre-escadaria-branca" = $TORRE + "Escadaria Espiral Grande | Amiguotaku"
  "torre-castelo-negro" = $TORRE + "Castelo Sombrio | Amiguotaku"
  "torre-sombria" = $TORRE + "Torre Sombria | Amiguotaku"
  "torre-monolito-gotico" = $TORRE + "Monolito Gótico Gigante | Amiguotaku"
  "d20-gigante" = "Dado D20 Gigante para RPG em Impressão 3D | Amiguotaku"
  "trex-articulado" = "Dinossauro Articulado em Impressão 3D | Amiguotaku"
}
# Peso de envio em kg (estimado; usado na tabela de frete por peso do Merchant)
$PESO_FEED = @{
  "torre-observador" = "0.6"; "torre-monge" = "0.6"; "deckbox-energias" = "0.2"; "dragao-articulado" = "0.3"
  "case-d20" = "0.2"; "case-classes" = "0.2"; "case-retangular" = "0.2"; "case-grimorio" = "0.4"
  "torre-de-dados" = "0.4"; "torre-dragao" = "0.8"; "torre-dragao-verde-caveira" = "0.5"; "torre-dragao-verde" = "0.7"
  "torre-arvore" = "0.6"; "torre-caveira" = "0.6"; "torre-calice" = "0.4"; "torre-espiral" = "0.4"
  "torre-escadaria-branca" = "0.6"; "torre-castelo-negro" = "0.8"; "torre-sombria" = "0.5"
  "torre-monolito-gotico" = "1.2"; "d20-gigante" = "0.3"; "trex-articulado" = "0.15"
}
$DESC_FEED = @{
  "deckbox-energias" = "Caixa para deck de cartas TCG impressa em 3D, com tampa de encaixe e símbolos em relevo em amarelo ou laranja. Comporta um deck com sleeves."
  "case-classes" = "Case redonda impressa em 3D com compartimentos individuais para até 7 dados poliédricos e tampa de encaixe com a classe do seu personagem (bárbaro, mago, ladino, clérigo e mais). Resistente, compacta e ótima para presentear jogadores e mestres de RPG de mesa."
}

function Esc($s) { [System.Net.WebUtility]::HtmlEncode([string]$s) }
function Grava($rel, $txt) { [IO.File]::WriteAllText((Join-Path $raiz $rel), $txt, $utf8) }

# Usa no app.js a mesma versão (?v=) que a página inicial usa
$appJs = [regex]::Match([IO.File]::ReadAllText((Join-Path $raiz "index.html"), [Text.Encoding]::UTF8), 'js/app.js[^"]*').Value
if (-not $appJs) { $appJs = "js/app.js" }
$js = [IO.File]::ReadAllText((Join-Path $raiz "js\dados.js"), [Text.Encoding]::UTF8)
$ini = $js.IndexOf("window.AMIGU_PRODUTOS")
$lista = $js.Substring($ini, $js.IndexOf("window.AMIGU_GALERIA") - $ini)

$produtos = @()
foreach ($m in [regex]::Matches($lista, '\{\s*id:\s*"[^"]+"[\s\S]*?\n  \}')) {
  $b = $m.Value
  function Campo($n) { $r = [regex]::Match($b, $n + ':\s*"((?:[^"\\]|\\.)*)"'); if ($r.Success) { $r.Groups[1].Value -replace '\\"', '"' } else { $null } }
  $p = [ordered]@{
    id = Campo "id"; nome = Campo "nome"; preco = Campo "preco"; resumo = Campo "resumo"; descricao = Campo "descricao"
    sumup = Campo "sumup"; video = Campo "video"; serie = Campo "serie"
    categorias = @([regex]::Matches([regex]::Match($b, 'categorias:\s*\[([^\]]*)\]').Groups[1].Value, '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value })
    placeholder = $b -match 'placeholder:\s*true'
    fotos = @()
  }
  $f = [regex]::Match($b, 'fotos\("([^"]+)",\s*(\d+)\)')
  if ($f.Success) { 1..[int]$f.Groups[2].Value | ForEach-Object { $p.fotos += "img/produtos/" + $f.Groups[1].Value + "/" + $_.ToString("00") + ".jpg" } }
  else { [regex]::Matches([regex]::Match($b, 'fotos:\s*\[([^\]]*)\]').Groups[1].Value, '"([^"]+)"') | ForEach-Object { $p.fotos += $_.Groups[1].Value } }
  $produtos += New-Object PSObject -Property $p
}

# Página própria: produto com preço, link da loja e que não seja amigurumi de personagem
$comPagina = $produtos | Where-Object { $_.preco -like "R$*" -and $_.sumup -and -not $_.placeholder -and ($_.categorias -notcontains "amigurumi") }

function Valor($preco) { ($preco -replace '[^\d,]', '') -replace ',', '.' }
function Sufixo($p) {
  $alvo = if ($p.categorias -contains "tcg") { "TCG e card games" } elseif ($p.categorias -contains "rpg") { "RPG de mesa" } else { "decoração nerd" }
  if ($p.categorias -contains "3d") { "impressão 3D para $alvo" } else { "para $alvo" }
}

$paginas = @()
foreach ($p in $comPagina) {
  $arq = "produto-" + $p.sumup + ".html"
  $url = $SITE + $arq
  $suf = Sufixo $p
  $titulo = "$($p.nome) | $suf | Amigu Otaku"
  $desc = "$($p.resumo) $($p.nome) em $suf, feita em São Paulo. Entrega em mãos na Grande SP e envio para todo o Brasil."
  if ($desc.Length -gt 160) { $desc = "$($p.resumo) Feito em São Paulo, envio para todo o Brasil." }
  $valor = Valor $p.preco
  $imgs = @($p.fotos | ForEach-Object { $SITE + $_ })
  $tipoCat = if ($p.categorias -contains "tcg") { @("TCG", "catalogo.html?cat=tcg") } else { @("RPG", "catalogo.html?cat=rpg") }

  $ld = [ordered]@{
    "@context" = "https://schema.org"
    "@graph" = @(
      [ordered]@{
        "@type" = "Product"; "@id" = $url + "#produto"; name = $p.nome; description = $p.descricao; image = $imgs; sku = $p.id
        brand = [ordered]@{ "@type" = "Brand"; name = "Amigu Otaku" }
        category = $suf
        offers = [ordered]@{
          "@type" = "Offer"; url = $url; priceCurrency = "BRL"; price = $valor
          availability = "https://schema.org/InStock"; itemCondition = "https://schema.org/NewCondition"
          seller = [ordered]@{ "@id" = $SITE + "#loja" }
        }
      },
      [ordered]@{
        "@type" = "BreadcrumbList"; itemListElement = @(
          [ordered]@{ "@type" = "ListItem"; position = 1; name = "Início"; item = $SITE },
          [ordered]@{ "@type" = "ListItem"; position = 2; name = $tipoCat[0]; item = $SITE + $tipoCat[1] },
          [ordered]@{ "@type" = "ListItem"; position = 3; name = $p.nome; item = $url }
        )
      }
    )
  }
  $ldTxt = ($ld | ConvertTo-Json -Depth 10)

  $alt = "$($p.nome), $suf, Amigu Otaku"
  $minis = ""
  if ($p.fotos.Count -gt 1 -or $p.video) {
    $minis = "<div class=`"miniaturas`">"
    for ($i = 0; $i -lt $p.fotos.Count; $i++) {
      $f = $p.fotos[$i]; $n = $i + 1
      $cur = if ($i -eq 0) { " aria-current=`"true`"" } else { "" }
      $minis += "<button type=`"button`" data-src=`"$f`"$cur aria-label=`"Foto $n`"><img src=`"$f`" alt=`"" + (Esc "$($p.nome), foto $n") + "`" loading=`"lazy`"></button>"
    }
    if ($p.video) { $minis += '<button type="button" class="mini-video" data-video="' + $p.video + '" aria-label="Ver vídeo"><img src="' + $p.fotos[0] + '" alt=""><span>▶</span></button>' }
    $minis += "</div>"
  }
  $msg = [uri]::EscapeDataString("Oi, Amigu Otaku! Tenho interesse em: $($p.nome). Pode me passar mais detalhes?")

  $html = @"
<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$(Esc $titulo)</title>
<meta name="description" content="$(Esc $desc)">
<link rel="canonical" href="$url">
<meta property="og:type" content="product">
<meta property="og:site_name" content="Amigu Otaku">
<meta property="og:locale" content="pt_BR">
<meta property="og:url" content="$url">
<meta property="og:title" content="$(Esc "$($p.nome) · Amigu Otaku")">
<meta property="og:description" content="$(Esc $p.resumo)">
<meta property="og:image" content="$($imgs[0])">
<meta property="product:price:amount" content="$valor">
<meta property="product:price:currency" content="BRL">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="img/marca/favicon.png">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600;700&family=Nunito:wght@400;700;800&display=swap" rel="stylesheet">
<link rel="stylesheet" href="css/style.css">
<script type="application/ld+json">
$ldTxt
</script>
</head>
<body data-pagina="produto">
<header id="topo"></header>

<main>
  <section class="secao" style="padding-top:32px">
    <div class="container">
      <nav aria-label="Você está em" style="margin-bottom:16px;font-weight:700"><a href="index.html">Início</a> › <a href="$($tipoCat[1])">$($tipoCat[0])</a> › <span>$(Esc $p.nome)</span></nav>
      <article class="modal-caixa produto-pagina" style="max-height:none;overflow:visible">
        <div class="modal-galeria"><div class="principal"><img src="$($p.fotos[0])" alt="$(Esc $alt)"></div>$minis</div>
        <div class="modal-info">
          <h1 style="font-size:1.9rem;margin:0">$(Esc $p.nome)</h1>
          <p style="margin:0;font-weight:700">$(Esc ($suf.Substring(0,1).ToUpper() + $suf.Substring(1)))</p>
          <div class="preco">$(Esc $p.preco)</div>
          <p class="desc">$(Esc $p.descricao)</p>
          <div class="botoes">
            <a class="btn btn-amarelo" target="_blank" rel="noopener" href="$LOJA$($p.sumup)">Comprar agora</a>
            <a class="btn btn-whats" target="_blank" rel="noopener" href="https://wa.me/5511993356119?text=$msg">Quero esse! (WhatsApp)</a>
          </div>
          <p class="nota">Peça feita em impressão 3D em São Paulo: cores e detalhes podem variar. Personalizamos cores sob encomenda. Entrega em mãos nas estações de metrô e trem da Grande SP e do ABC, ou envio para todo o Brasil.</p>
          <p><a href="$($tipoCat[1])">Ver mais acessórios de $($tipoCat[0])</a> · <a href="encomendas.html">Pedir sob encomenda</a></p>
        </div>
      </article>
    </div>
  </section>
</main>

<footer id="rodape"></footer>

<script src="js/config.js"></script>
<script src="js/dados.js"></script>
<script src="js/app.js?v=20261117"></script>
<script>
document.querySelectorAll(".produto-pagina .miniaturas button").forEach(function (b) {
  b.addEventListener("click", function () {
    var pr = document.querySelector(".produto-pagina .principal");
    pr.innerHTML = b.hasAttribute("data-video")
      ? '<video src="' + b.getAttribute("data-video") + '" controls autoplay muted playsinline style="width:100%;height:100%;object-fit:contain;background:#000"></video>'
      : '<img src="' + b.getAttribute("data-src") + '" alt="' + b.querySelector("img").alt + '">';
    document.querySelectorAll(".produto-pagina .miniaturas button").forEach(function (x) { x.removeAttribute("aria-current"); });
    b.setAttribute("aria-current", "true");
  });
});
</script>
</body>
</html>
"@
  Grava $arq $html
  $paginas += $arq
}

# ---------- Páginas dos tamanhos de amigurumi (produto-amigu-*.html) ----------
# Lidas de window.AMIGU_TAMANHOS (só tipo "amigurumi"), com fotos de exemplo da galeria daquele tamanho.
$blocoTam = $js.Substring($js.IndexOf("window.AMIGU_TAMANHOS"))
$blocoTam = $blocoTam.Substring(0, $blocoTam.IndexOf("window.AMIGU_GALERIA_TAMANHO"))
$blocoGal = $js.Substring($js.IndexOf("window.AMIGU_GALERIA = {"))
$blocoGal = $blocoGal.Substring(0, $blocoGal.IndexOf("};"))
$blocoGalTam = $js.Substring($js.IndexOf("window.AMIGU_GALERIA_TAMANHO"))
$blocoGalTam = $blocoGalTam.Substring(0, $blocoGalTam.IndexOf("};"))
$nomeGal = @{}; foreach ($m in [regex]::Matches($blocoGal, '(\d+):\s*"([^"]+)"')) { $nomeGal[[int]$m.Groups[1].Value] = $m.Groups[2].Value }
$tamGal = @{}; foreach ($m in [regex]::Matches($blocoGalTam, '(\d+):\s*"([A-Z]+)"')) { $tamGal[[int]$m.Groups[1].Value] = $m.Groups[2].Value }

function Lista($b, $n) { @([regex]::Matches([regex]::Match($b, $n + ':\s*\[([\s\S]*?)\]').Groups[1].Value, '"((?:[^"\\]|\\.)*)"') | ForEach-Object { $_.Groups[1].Value -replace '\\"', '"' }) }
$tamanhos = @()
foreach ($m in [regex]::Matches($blocoTam, '\{ id: "([A-Z]+)", tipo: "amigurumi"[\s\S]*?"\] \}')) {
  $b = $m.Value
  function CampoT($n) { $r = [regex]::Match($b, $n + ':\s*"((?:[^"\\]|\\.)*)"'); if ($r.Success) { $r.Groups[1].Value -replace '\\"', '"' } else { $null } }
  $tamanhos += New-Object PSObject -Property ([ordered]@{
    id = $m.Groups[1].Value; nome = CampoT "nome"; medida = CampoT "medida"; preco = CampoT "preco"; sumup = CampoT "sumup"; resumo = CampoT "resumo"
    aPartir = $b -match 'aPartir:\s*true'; fotos = Lista $b "fotosLoja"; descricao = Lista $b "descricao"
  })
}
function Curto($t) { if ($t.id -eq "GG") { "Gigante" } else { $t.id } }

$paginasAmigu = @()
foreach ($t in $tamanhos) {
  $arq = "produto-" + $t.sumup + ".html"
  $url = $SITE + $arq
  $valor = Valor $t.preco
  $precoTxt = $(if ($t.aPartir) { "a partir de " } else { "" }) + $t.preco
  $titulo = "$($t.nome): amigurumi personalizado de $($t.medida) | Amigu Otaku"
  $desc = "Amigurumi personalizado $($t.medida), feito à mão em crochê com o personagem que você escolher. $precoTxt. Envio para todo o Brasil."
  $imgs = @($t.fotos | ForEach-Object { $SITE + $_ })
  # Exemplos da galeria com este tamanho (com nome primeiro)
  $nums = @($tamGal.Keys | Where-Object { $tamGal[$_] -eq $t.id } | Sort-Object { if ($nomeGal[$_]) { 0 } else { 1 } }, { $_ })
  $exemplos = ($nums | ForEach-Object {
    $src = "img/amigurumi/" + $_.ToString("00") + ".jpg"
    $nm = if ($nomeGal[$_]) { $nomeGal[$_] } else { "Amigu sob encomenda" }
    "<figure class=`"ex`"><img src=`"$src`" alt=`"" + (Esc "Amigurumi $nm, tamanho $($t.nome)") + "`" loading=`"lazy`"><figcaption>" + (Esc $nm) + "</figcaption></figure>"
  }) -join "`n          "
  $outros = ($tamanhos | Where-Object { $_.id -ne $t.id } | ForEach-Object {
    "<a class=`"outro-tam`" href=`"produto-$($_.sumup).html`"><img src=`"$($_.fotos[0])`" alt=`"`" loading=`"lazy`"><strong>" + (Esc $_.nome) + "</strong><span>" + (Esc $_.medida) + " · " + (Esc ($(if ($_.aPartir) { "a partir de " } else { "" }) + $_.preco)) + "</span></a>"
  }) -join "`n          "
  $paragrafos = ($t.descricao | ForEach-Object { "<p class=`"desc`">" + (Esc $_) + "</p>" }) -join "`n          "

  $oferta = if ($t.aPartir) {
    [ordered]@{ "@type" = "AggregateOffer"; url = $url; priceCurrency = "BRL"; lowPrice = $valor; offerCount = 1; availability = "https://schema.org/PreOrder"; seller = [ordered]@{ "@id" = $SITE + "#loja" } }
  } else {
    [ordered]@{ "@type" = "Offer"; url = $url; priceCurrency = "BRL"; price = $valor; availability = "https://schema.org/PreOrder"; itemCondition = "https://schema.org/NewCondition"; seller = [ordered]@{ "@id" = $SITE + "#loja" } }
  }
  $ld = [ordered]@{
    "@context" = "https://schema.org"
    "@graph" = @(
      [ordered]@{
        "@type" = "Product"; "@id" = $url + "#produto"; name = "$($t.nome) - amigurumi personalizado $($t.medida)"; description = ($t.descricao -join " "); image = $imgs; sku = "amigu-" + $t.id.ToLower()
        brand = [ordered]@{ "@type" = "Brand"; name = "Amigu Otaku" }; material = "Crochê (fio de algodão)"; category = "Amigurumi personalizado"
        size = $t.medida; offers = $oferta
      },
      [ordered]@{
        "@type" = "BreadcrumbList"; itemListElement = @(
          [ordered]@{ "@type" = "ListItem"; position = 1; name = "Início"; item = $SITE },
          [ordered]@{ "@type" = "ListItem"; position = 2; name = "Amigurumis"; item = $SITE + "amigurumis.html" },
          [ordered]@{ "@type" = "ListItem"; position = 3; name = $t.nome; item = $url }
        )
      }
    )
  }
  $ldTxt = ($ld | ConvertTo-Json -Depth 10)

  $minis = "<div class=`"miniaturas`">"
  for ($i = 0; $i -lt $t.fotos.Count; $i++) {
    $f = $t.fotos[$i]; $n = $i + 1
    $cur = if ($i -eq 0) { " aria-current=`"true`"" } else { "" }
    $minis += "<button type=`"button`" data-src=`"$f`"$cur aria-label=`"Foto $n`"><img src=`"$f`" alt=`"" + (Esc "$($t.nome), foto $n") + "`" loading=`"lazy`"></button>"
  }
  $minis += "</div>"
  $msg = [uri]::EscapeDataString("Oi, Amigu Otaku! Quero um $($t.nome) ($($t.medida)). O personagem é: ")

  $html = @"
<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$(Esc $titulo)</title>
<meta name="description" content="$(Esc $desc)">
<link rel="canonical" href="$url">
<meta property="og:type" content="product">
<meta property="og:site_name" content="Amigu Otaku">
<meta property="og:locale" content="pt_BR">
<meta property="og:url" content="$url">
<meta property="og:title" content="$(Esc "$($t.nome) · amigurumi personalizado $($t.medida)")">
<meta property="og:description" content="$(Esc $t.resumo)">
<meta property="og:image" content="$($imgs[0])">
<meta property="product:price:amount" content="$valor">
<meta property="product:price:currency" content="BRL">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="img/marca/favicon.png">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600;700&family=Nunito:wght@400;700;800&display=swap" rel="stylesheet">
<link rel="stylesheet" href="css/style.css">
<style>
.amigu-exemplos{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:14px}
.amigu-exemplos .ex{margin:0;background:#fff;border:3px solid var(--tinta,#222);border-radius:16px;overflow:hidden}
.amigu-exemplos .ex img{display:block;width:100%;aspect-ratio:1;object-fit:cover}
.amigu-exemplos figcaption{padding:6px 10px;font-weight:700;font-size:.9rem}
.amigu-passos{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:14px;padding:0;list-style:none;counter-reset:p}
.amigu-passos li{background:#fff;border:3px solid var(--tinta,#222);border-radius:16px;padding:14px 16px;counter-increment:p}
.amigu-passos li::before{content:counter(p);display:inline-grid;place-items:center;width:30px;height:30px;border-radius:50%;background:var(--amarelo,#ffd84d);font-weight:800;margin-right:8px}
.outros-tam{display:grid;grid-template-columns:repeat(auto-fill,minmax(170px,1fr));gap:14px}
.outro-tam{display:flex;flex-direction:column;gap:4px;background:#fff;border:3px solid var(--tinta,#222);border-radius:16px;padding:10px;text-decoration:none;color:inherit}
.outro-tam img{width:100%;aspect-ratio:1;object-fit:cover;border-radius:10px}
</style>
<script type="application/ld+json">
$ldTxt
</script>
</head>
<body data-pagina="amigurumis">
<header id="topo"></header>

<main>
  <section class="secao" style="padding-top:32px">
    <div class="container">
      <nav aria-label="Você está em" style="margin-bottom:16px;font-weight:700"><a href="index.html">Início</a> › <a href="amigurumis.html">Amigurumis</a> › <span>$(Esc $t.nome)</span></nav>
      <article class="modal-caixa produto-pagina" style="max-height:none;overflow:visible">
        <div class="modal-galeria"><div class="principal"><img src="$($t.fotos[0])" alt="$(Esc "$($t.nome), amigurumi personalizado de $($t.medida), Amigu Otaku")"></div>$minis</div>
        <div class="modal-info">
          <h1 style="font-size:1.9rem;margin:0">$(Esc $t.nome)</h1>
          <p style="margin:0;font-weight:700">Amigurumi personalizado · $(Esc (Curto $t)) · $(Esc $t.medida)</p>
          <div class="preco">$(Esc $precoTxt)</div>
          $paragrafos
          <div class="botoes">
            <a class="btn btn-amarelo" target="_blank" rel="noopener" href="$LOJA$($t.sumup)">Comprar agora</a>
            <a class="btn btn-whats" target="_blank" rel="noopener" href="https://wa.me/5511993356119?text=$msg">Quero esse! (WhatsApp)</a>
          </div>
          <p class="nota">Feito à mão em crochê, com algodão e enchimento antialérgico. Cada peça é única: cores e detalhes podem variar. Entrega em mãos nas estações de metrô e trem da Grande SP e do ABC, ou envio para todo o Brasil.</p>
        </div>
      </article>
    </div>
  </section>

  <section class="secao" style="padding-top:0">
    <div class="container">
      <div class="secao-cab"><h2>Como pedir o seu $(Esc $t.nome)</h2></div>
      <ol class="amigu-passos">
        <li>Escolha o personagem: anime, game, filme ou desenho.</li>
        <li>Clique em <strong>Comprar agora</strong> e escreva o personagem no campo de observação, ou fale com a gente no WhatsApp.</li>
        <li>A Kelly faz o seu Amigu à mão, ponto por ponto, em crochê.</li>
        <li>Receba em mãos na Grande SP e no ABC, retire em um evento ou receba pelos Correios.</li>
      </ol>
    </div>
  </section>

  <section class="secao" style="padding-top:0">
    <div class="container">
      <div class="secao-cab">
        <h2>Amigus que já fizemos no tamanho $(Esc (Curto $t))</h2>
        <p class="lead">Exemplos reais feitos pela Amigu Otaku. O seu pode ser qualquer personagem.</p>
      </div>
      <div class="amigu-exemplos">
          $exemplos
      </div>
    </div>
  </section>

  <section class="secao" style="padding-top:0">
    <div class="container">
      <div class="secao-cab"><h2>Outros tamanhos</h2></div>
      <div class="outros-tam">
          $outros
      </div>
      <p style="margin-top:18px"><a href="amigurumis.html">Ver todos os amigurumis</a> · <a href="encomendas.html">Fazer uma encomenda especial</a></p>
    </div>
  </section>
</main>

<footer id="rodape"></footer>

<script src="js/config.js"></script>
<script src="js/dados.js"></script>
<script src="$appJs"></script>
<script>
document.querySelectorAll(".produto-pagina .miniaturas button").forEach(function (b) {
  b.addEventListener("click", function () {
    document.querySelector(".produto-pagina .principal").innerHTML = '<img src="' + b.getAttribute("data-src") + '" alt="' + b.querySelector("img").alt + '">';
    document.querySelectorAll(".produto-pagina .miniaturas button").forEach(function (x) { x.removeAttribute("aria-current"); });
    b.setAttribute("aria-current", "true");
  });
});
</script>
</body>
</html>
"@
  Grava $arq $html
  $paginasAmigu += $arq
}

# ---------- sitemap.xml ----------
$urls = @("", "catalogo.html", "amigurumis.html", "encomendas.html", "trocas-e-devolucoes.html", "links/") + $paginasAmigu + $paginas
$sm = '<?xml version="1.0" encoding="UTF-8"?>' + "`n" + '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' + "`n"
foreach ($u in $urls) { $sm += "  <url><loc>$SITE$u</loc><lastmod>$HOJE</lastmod></url>`n" }
$sm += "</urlset>`n"
Grava "sitemap.xml" $sm

# ---------- merchant/produtos.xml ----------
New-Item -ItemType Directory -Force (Join-Path $raiz "merchant") | Out-Null
$it = ""
foreach ($id in $MERCHANT) {
  $p = $comPagina | Where-Object { $_.id -eq $id }
  if (-not $p) { Write-Warning "Produto $id não encontrado ou sem página"; continue }
  $extra = ($p.fotos | Select-Object -Skip 1 -First 10 | ForEach-Object { "      <g:additional_image_link>$SITE$_</g:additional_image_link>" }) -join "`n"
  $tipo = if ($p.categorias -contains "tcg") { "Acessórios de TCG &gt; Deck box" } elseif ($p.id -like "case-*") { "Acessórios de RPG &gt; Case para dados" } elseif ($p.categorias -contains "rpg") { "Acessórios de RPG &gt; Torre de dados" } else { "Produtos nerd &gt; Impressão 3D" }
  $it += @"
    <item>
      <g:id>$($p.id)</g:id>
      <g:title>$(Esc $(if ($TITULO_FEED[$p.id]) { $TITULO_FEED[$p.id] } else { "$($p.nome) | Amiguotaku" }))</g:title>
      <g:description>$(Esc (($(if ($DESC_FEED[$p.id]) { $DESC_FEED[$p.id] } else { $p.descricao })) + " Feito pela Amiguotaku em São Paulo, com envio para todo o Brasil."))</g:description>
      <g:link>${SITE}produto-$($p.sumup).html</g:link>
      <g:image_link>$SITE$($p.fotos[0])</g:image_link>
$extra
      <g:price>$(Valor $p.preco) BRL</g:price>
      <g:availability>in_stock</g:availability>
      <g:condition>new</g:condition>
      <g:brand>Amiguotaku</g:brand>
      <g:shipping_weight>$(if ($PESO_FEED[$p.id]) { $PESO_FEED[$p.id] } else { "0.3" }) kg</g:shipping_weight>
      <g:identifier_exists>no</g:identifier_exists>
      <g:product_type>$tipo</g:product_type>
    </item>

"@
}
$feed = @"
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:g="http://base.google.com/ns/1.0">
  <channel>
    <title>Amigu Otaku</title>
    <link>$SITE</link>
    <description>Acessórios de RPG e TCG impressos em 3D</description>
$it  </channel>
</rss>
"@
Grava "merchant\produtos.xml" $feed

Write-Host ("Páginas de produto: " + $paginas.Count + " | Páginas de amigurumi: " + $paginasAmigu.Count + " | sitemap.xml e merchant/produtos.xml atualizados")
