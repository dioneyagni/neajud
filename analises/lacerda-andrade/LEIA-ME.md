# Lacerda Andrade: solicitação × arquivo × tênis pronto

Análise de 03/12/2026 da pasta `\\TRUENAS\servidor\00 DESENVOLVIMENTO\LOCALIZADOS\LACERDA ANDRADE`
(cabedais de tênis knit sublimados, catálogo BOX200, referências BX27xx). O objetivo é ligar
cada **solicitação** (foto do tênis na montagem do CDR) ao **arquivo** de produção (TIFF) e ao
**tênis pronto** (foto do catálogo), para depois vincular tudo à mão no neajud
(Arte + Arquivo + AprovacaoArte).

Não é código do aplicativo: é material de apoio. O NAS foi **só lido**; nada foi gravado lá.

## O que tem aqui

| Caminho | Conteúdo |
|---|---|
| `tabela.html` | A tabela. Abre sozinha no navegador (as imagens estão embutidas). Um bloco por modelo, filtro fem/masc. |
| `imagens/montagem/<origem>/` | Fotos da montagem extraídas de cada `.cdr` (`nas_…`) ou `.ai` (`ai_…`), em JPEG de até 1000 px. O `x_NN` é o índice da imagem dentro do arquivo. |
| `imagens/tiffs/` | Miniaturas dos TIFFs atuais do NAS (raiz, `nop`, `v1`, `rep`, `cat`). O nome é um hash do caminho; `indice.csv` diz qual arquivo é cada uma. |
| `imagens/catalogo/` | Cada tênis recortado das capturas do catálogo BOX200 (`Amostras\fotos-2` e as `bx27xx*.jpeg` da lixeira). `pNN` é a página. |
| `scripts/` | Os scripts Python que geraram tudo (ordem abaixo). |

## Como ler a tabela

Colunas: **Bloco** (fem / masc; Mod 15 usa só o 38) · **Solicitação** (foto da montagem, número
e origem) · **Arquivo** (TIFF com status, tamanho em px, escala e versões) · **Tênis pronto**
(sugestão do catálogo).

- **Número:** o número escrito em cada foto da montagem é o número do arquivo (`36-04.tif`).
  Um número repetido no mesmo bloco ganha um segundo número (`36-04-02`). 36 = bloco feminino,
  40 = masculino.
- **Ligação "pelo número":** quando o mesmo número aparece várias vezes, a **cor** decide qual
  foto vai com qual TIFF (atribuição ótima pela distância de cor).
- **Ligação "pela cor":** TIFFs com nome de cor (Austin, Seol, Brooklyn, Mod 5, Mod 12, London)
  vão para a foto mais parecida do mesmo bloco. Mostra a distância (quanto menor, melhor).
  Conferir as que passam de ~25.
- **Status:** `atual` = raiz da pasta do modelo; `NOP` = pasta `nop` (não aprovada);
  `v1 · não aprovada` = pedidos numerados antigos (Mod 5 em out/2026).
- **Catálogo:** sugestão automática por cor, só mostrada quando a cor é bem próxima. As fotos do
  catálogo são renders diferentes dos da montagem, então serve só como pista.
- Linhas sem foto ("nome de cor sem foto parecida", "número sem foto") são TIFFs que não
  acharam par.

### Pendências conhecidas

- Os números das fotos foram lidos a olho (não há OCR); alguns estão cortados na imagem
  (London, Hanover). Ficam em `scripts/rotulos.py`.
- **Cairo** e `MODELO BRONK-completo.ai` não foram extraídos: são `.ai` do Illustrator com
  compressão Zstandard e precisam do pacote `zstandard`.
- Ligações pela cor a conferir: alguns pares do Seol, Bronx 04 e Miami 07 azul/verde.

## Como as imagens foram extraídas (sem Corel nem Illustrator)

- **`.cdr` X4+ novo** (zip): `content/data/Bitmaps.dat` guarda os bitmaps crus (24 bits BGR,
  32 bits CMYK, 8 bits de máscara), com as linhas de baixo para cima.
- **`.cdr` antigo** (zip com `content/riffData.cdr`): o corpo está comprimido com zlib depois de
  `cmpr`/`CPng`. Descomprimido, os registros são iguais aos do novo.
- **`.ai` exportado do Corel:** um stream ASCIIHex+Flate com o PostScript nativo; cada
  `%AI5_BeginRaster` traz a matriz (posição na página), w, h e os pixels em hex.
  A posição separa o bloco fem do masc e dá a ordem de cima para baixo, da esquerda para a direita.
- **`.ai` do Illustrator 2021:** `AIPrivateData*` concatenados; depois de `%AI12_CompressedData`
  vem zlib com o mesmo PostScript (pixels em binário).
- **TIFFs:** CMYK LZW lidos com Pillow (o tifffile precisaria do `imagecodecs`).

## Scripts (Python 3.12: Pillow, numpy, opencv, tifffile, scipy)

`W` é a pasta de trabalho, onde ficam os JSONs intermediários; eles não estão versionados.

1. `inventario.py <W>\inventario.json`: lê NAS + lixeira (tamanho, hash rápido, metadados TIFF/XMP).
2. `analise.py <W>`: modelo, tamanho, escala, linhagem → `analise.json`.
3. `cdr_bitmaps.py <cdr> <saída> x` e `ai_raster.py <ai> <saída>`: fotos da montagem
   (`ordem_ai.py` monta a folha de contato na ordem da página).
4. `thumbs.py <W>`: miniaturas dos TIFFs do NAS.
5. `cat_crops.py <W>`: recorta os tênis do catálogo.
6. `casar2.py <W>` (mapa página→modelo) e `casar_tif.py <W>`: sugestões de catálogo por cor.
7. `rotulos.py`: números lidos em cada foto (editar aqui para corrigir).
8. `tabela2.py <W>`: gera a tabela (usa `ligar.py`, `cor.py`, `tabela_css.txt`);
   `folha_lig.py` gera folhas para conferir os pares foto↔TIFF.
