"""Números lidos (à vista) em cada foto da montagem do CDR. bloco: F/M/B(base)/?.
Leitura visual em 03/12/2026; '?' = número cortado na foto."""
M = "M"; F = "F"; B = "B"
ROT = {
 "2722 Mod 12": ("nas_2722_Mod_12_Lamborguine_OK_Arquivos_sublimado_md_12_cdr", "sublimado md 12.cdr", {
   0: ("base", B), 1: ("51", M), 2: ("42", "?"), 3: ("1", M), 4: ("25", M), 5: ("24", M), 6: ("2", M), 7: ("40", M),
   8: ("61", F), 9: ("32", F), 10: ("83", M), 11: ("1", F), 12: ("50", F), 13: ("43", F), 14: ("15", "?"),
   15: ("20", "?"), 16: ("82", "?")}),
 "2747 Hanover": ("nas_2747_Hanover_cronos___OK_Arquivos_sublimado_modelo_hanov", "sublimado modelo hanover.cdr", {
   0: ("05", F), 1: ("11", F), 2: ("67", F), 3: ("58", F), 4: ("13", F), 5: ("93", F), 6: ("31", F), 7: ("51?", F),
   8: ("16", F), 9: ("20", F), 10: ("02", M), 11: ("03", M), 12: ("01", M), 13: ("01", M), 14: ("02", M),
   15: ("09", M), 16: ("08", M), 17: ("04", M), 18: ("03", M)}),
 "2745 London": ("nas_2745_london_lamborguine___OK_Arquivos_sublimado_london_c", "sublimado london.cdr.zip", {
   0: ("base", B), 1: ("02", F), 2: ("10", F), 3: ("02", F), 4: ("01", F), 5: ("01", F), 6: ("05?", F), 7: ("05", F),
   8: ("06", F), 9: ("10", F), 10: ("04", F), 11: ("03?", F), 12: ("04", F), 13: ("10", F), 14: ("01", F),
   15: ("10", F), 16: ("04", F), 17: ("02", F), 18: ("10", F), 19: ("09", F), 20: ("base", M), 21: ("04", M),
   22: ("?", M), 23: ("08", M), 24: ("10", M), 25: ("08", M), 26: ("09", M), 27: ("01", M), 28: ("?", M),
   29: ("09", M), 30: ("07", M), 31: ("06", M), 32: ("03", M), 33: ("09", M)}),
 "2750 Miami": ("ai_miami2", "sublimado miame (2).ai", {
   12: ("07", F), 13: ("06", F), 14: ("07", F), 15: ("03", F), 16: ("01", F), 17: ("08", F), 18: ("08", F),
   19: ("05", F), 20: ("07", F), 1: ("10", M), 4: ("01", M), 0: ("01", M), 5: ("04", M), 2: ("07", M), 3: ("05", M)}),
 "2759 Madri": ("nas_2759_Madri_lamborguine___OK_Arquivos_sublimado_madri_cdr", "sublimado madri.cdr.zip", {
   0: ("base", B), 1: ("10", F), 2: ("05", F), 3: ("01", F), 4: ("02", F), 5: ("10", F), 6: ("08", F), 7: ("?", F),
   8: ("01", F), 9: ("04", F), 10: ("01", M), 11: ("01", M), 12: ("02", M), 13: ("07", M), 14: ("10", M),
   15: ("02", M), 16: ("02", M), 17: ("01", M), 18: ("?", M), 19: ("01", M)}),
 "Mod 9": ("nas_Mod_9_lamborguine_Arquivos_md_09_sublimado_cdr_zip", "md 09 sublimado.cdr.zip", {
   0: ("35", F), 1: ("93", F), 2: ("41", F), 3: ("117", F), 4: ("01", F), 5: ("61", F), 6: ("91", F), 7: ("08", F),
   8: ("02", F), 9: ("21", M), 10: ("03", M), 11: ("27", M), 12: ("37", M), 13: ("43", M), 14: ("17", M),
   15: ("58", M), 16: ("20", M)}),
 "2761 Seol": ("nas_2761_Seol_Lamborguine___OK_Arquivos_sublimado_mod_seol_c", "sublimado mod seol.cdr.zip", {
   0: ("base", B), 5: ("05", M), 6: ("05", F), 7: ("07", F), 8: ("02", M), 9: ("03", "?"), 10: ("01", M),
   11: ("08", M), 12: ("05", M), 13: ("08", F), 14: ("01", F), 15: ("10", F), 16: ("07", "?"), 17: ("10", "?"),
   18: ("10", M), 19: ("03", M), 20: ("10", M)}),
 "2751 Vegas": ("nas_2751_Vegas_Zanete_Arquivos_sublimado_mod_vegas_cdr", "sublimado mod vegas.cdr", {
   0: ("08", M), 1: ("02", M), 2: ("02", M), 3: ("06", M), 4: ("03", M), 5: ("03", M), 6: ("02", M), 7: ("01", M),
   8: ("02", M), 9: ("10", M), 10: ("02", M)}),
 "2751 Vegas ": ("nas_2751_Vegas_Zanete_CORES__VEGAS_FEMININO_cdr_zip", "CORES  VEGAS FEMININO.cdr.zip", {
   0: ("01", F), 1: ("02", F), 2: ("03", F), 3: ("02", F), 4: ("10", F), 5: ("08", F), 6: ("01", F), 7: ("05", F)}),
 "2744 Austin": ("nas_2744_Austin_cronos___OK_Nop_sublimado_mode_austin_cdr", "Nop/sublimado mode austin.cdr", {
   i: ("", "?") for i in range(17)}),
 "2742 Mod 15": ("nas_2742_Mod_15_Lamborguine_OK_arquivos_sublimado_modelo_15_", "sublimado modelo 15.cdr.zip", {
   0: ("05", M), 1: ("02", M), 2: ("03", M), 3: ("09", M), 4: ("06", M), 5: ("02", M), 6: ("04", M), 7: ("01", F),
   8: ("08", F), 9: ("07", F), 10: ("01", F), 11: ("07", F), 12: ("10", F), 13: ("01", F), 14: ("08", F),
   15: ("08", F), 16: ("10", F), 17: ("02", F)}),
 "2759 Madri ": ("nas_2759_Madri_Cronos_SUBLIMADO_MODELO_2759_cdr_zip", "Madri-Cronos/SUBLIMADO MODELO 2759.cdr.zip", {
   0: ("cores", B), 1: ("Branco / Marinho", M)}),
}
ROT.update({
 "2723 Mod 5": ("ai_mod5", "sublimado md05.ai", {
   3: ("09", M), 0: ("06", M), 2: ("01", M), 5: ("02", M), 1: ("03", M), 9: ("02", M, "base off"), 11: ("06", M),
   4: ("04", M), 6: ("01", M), 10: ("01", M), 8: ("01", M),
   13: ("03", F), 12: ("01", F), 18: ("06", F), 17: ("03", F), 19: ("06", F), 7: ("07", F), 14: ("04", F),
   15: ("02?", F), 16: ("02", F)}),
 "2746 Brooklyn": ("ai_brooklyn", "sublimado mod broklin.ai", {
   8: ("122", F, "off + rosa bebê"), 15: ("79", F, "rosé + marrom chocolate"), 11: ("1", F, "cinza gelo + rosa bebê"),
   10: ("91", F, "café + rosa bebê"), 16: ("12", F, "prata + lilás"), 12: ("67", F, "grafite + pink"),
   14: ("15", F, "off + pink"), 13: ("35", F, "off + rosa antigo"), 9: ("101", F, "prata + rosa bebê"),
   0: ("11", M, "preto→grafite | preto | off"), 3: ("19", M, "cinza→limão | grafite | preta"),
   1: ("60", M, "azul jeans→azul céu | azul jeans | off"), 2: ("51", M, "grafite→preto | preto | preta"),
   6: ("30", M, "off→taupe / off / off"), 4: ("24", M, "vermelho→bordô / marinho / off"),
   5: ("12", M, "prata→cinza gelo | cinza claro | off"), 7: ("82", M, "grafite + azul royal | sola off")}),
 "Bronx": ("ai_bronx", "MODELO BRONK.cdr.ai", {
   0: ("?", M), 1: ("10", M, "bronze/taupe/off"), 3: ("02", M, "prata/cinza gelo/off"), 2: ("?", M),
   4: ("04", M, "titânio/limão neon/preta"), 5: ("05", M, "grafite metálico/preto/preta"),
   6: ("10", M, "grafite metálico/bordô/off"), 7: ("09", M, "prata/marinho/off"), 9: ("08", M, "grafite metálico/preto/preta"),
   13: ("07", M, "prata/cinza gelo/off"),
   12: ("03", F, "rosé/rosa blush/off"), 10: ("06", F, "prata/lilás/off"), 8: ("05", F, "titânio/pink/preta"),
   11: ("09", F, "rosé/vinho/off"), 15: ("02", F, "prata/branco/off"), 14: ("01", F, "prata/branco/off"),
   16: ("01", F, "champagne/chocolate/off")}),
})
# Austin: nomes de cor sugeridos pela cor da foto (sem número na montagem)
AUSTIN_COR = {0: "rosa bb", 1: "marron", 3: "azul-bb", 4: "preto-pink-38", 5: "bege-marron", 7: "bege",
              8: "marinho-verde", 11: "azul-azul", 13: "vermelho", 14: "preto-grafite"}
