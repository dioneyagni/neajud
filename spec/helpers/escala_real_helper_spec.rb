require "rails_helper"

RSpec.describe EscalaRealHelper, type: :helper do
  def com_previa(arquivo, largura_px:, altura_px:, dpi: 300)
    versao = create(:arquivo_version, arquivo: arquivo, approved: true)
    arquivo.update!(approved_version: versao)
    ArquivoImageMetadata.create!(arquivo_version: versao, width_px: largura_px, height_px: altura_px, dpi: dpi)
    caminho = File.join(versao.storage_dir, "preview", "preview.png")
    FileUtils.mkdir_p(File.dirname(caminho))
    system("convert", "-size", "20x10", "xc:red", caminho)
    versao.update!(preview_file: caminho)
    arquivo.reload
  end

  describe "#peca_em_escala" do
    it "draws the arte's largest measured piece, its width in cm" do
      pequena = com_previa(create(:arquivo, category: "artes"), largura_px: 600, altura_px: 300)
      grande = com_previa(create(:arquivo, category: "artes", arte: pequena.arte), largura_px: 3000, altura_px: 600)
      peca = helper.peca_em_escala(pequena)
      expect([ peca.arquivo, peca.largura_cm ]).to eq([ grande, 25.4 ])
    end

    it "points at the thumbnail, not the whole preview" do
      arquivo = com_previa(create(:arquivo, category: "artes"), largura_px: 300, altura_px: 300)
      expect(helper.peca_em_escala(arquivo).miniatura).to include("tamanho=miniatura")
    end

    it "is nil for a piece without DPI, and for one without a preview" do
      sem_dpi = com_previa(create(:arquivo, category: "artes"), largura_px: 300, altura_px: 300, dpi: 0)
      sem_previa = create(:arquivo, category: "artes")
      expect([ helper.peca_em_escala(sem_dpi), helper.peca_em_escala(sem_previa) ]).to eq([ nil, nil ])
    end
  end

  describe "#pecas_da_arte_em_escala" do
    it "gives one piece per part, the part's largest file, named by the part" do
      cabedal = create(:peca, nome: "Cabedal")
      lingua = create(:peca, nome: "Língua")
      pequeno = com_previa(create(:arquivo, category: "artes", peca: cabedal), largura_px: 600, altura_px: 300)
      grande = com_previa(create(:arquivo, category: "artes", arte: pequeno.arte, peca: cabedal), largura_px: 3000, altura_px: 600)
      com_previa(create(:arquivo, category: "artes", arte: pequeno.arte, peca: lingua), largura_px: 900, altura_px: 300)
      pecas = helper.pecas_da_arte_em_escala(pequeno.arte.reload)
      expect(pecas.map { |p| [ p.parte, p.arquivo, p.largura_cm ] }).to contain_exactly([ "Cabedal", grande, 25.4 ], [ "Língua", anything, 7.62 ])
    end

    it "leaves out a part with no measure" do
      sem_previa = create(:arquivo, category: "artes", peca: create(:peca))
      expect(helper.pecas_da_arte_em_escala(sem_previa.arte)).to eq([])
    end
  end

  describe "#rotulo_da_escala" do
    it "names the file and its width with a decimal comma" do
      arquivo = com_previa(create(:arquivo, category: "artes", filename: "bluey", extension: "tif"), largura_px: 3000, altura_px: 600)
      expect(helper.rotulo_da_escala(helper.peca_em_escala(arquivo))).to eq("bluey.tif · 25,4 cm")
    end
  end
end
