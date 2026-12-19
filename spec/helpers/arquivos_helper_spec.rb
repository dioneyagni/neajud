require "rails_helper"

RSpec.describe ArquivosHelper, type: :helper do
  describe "#processamento_label" do
    it "names the queued states and humanizes the rest" do
      expect(%w[pending processing failed].map { |s| helper.processamento_label(s) }).to eq([ "Na fila", "Processando", "Failed" ])
    end
  end

  describe "#partes_da_arte" do
    let(:arte) { create(:arquivo, category: "artes").arte }

    def consultas
      total = 0
      inscricao = ActiveSupport::Notifications.subscribe("sql.active_record") { |*, dados| total += 1 unless dados[:name] == "SCHEMA" }
      yield
      total
    ensure
      ActiveSupport::Notifications.unsubscribe(inscricao)
    end

    it "asks the arte's files once per render, however many helpers read them" do
      helper.partes_da_arte(arte)
      expect(consultas { 3.times { helper.partes_da_arte(arte) } }).to eq(0)
    end

    it "uses the files the gallery loaded for the whole page instead of asking" do
      principal = Arquivo.where(arte_id: arte.id).includes(*Arte::INCLUDES_DA_PARTE).first
      helper.instance_variable_set(:@ativos_por_arte, { arte.id => [ principal ] })
      expect([ consultas { helper.partes_da_arte(arte) }, helper.partes_da_arte(arte).values.flatten ]).to eq([ 0, [ principal ] ])
    end
  end

  describe "#grade_proposta" do
    it "deduces the grade from the detected names while the corte has no type" do
      corte = create(:arquivo, :corte)
      create(:tamanho, arquivo: corte, position: 1, nome: "35")
      create(:tamanho, arquivo: corte, position: 2, nome: "37")
      expect(helper.grade_proposta(corte)).to eq(tipo: "impar", tamanhos: [ { nome: "34-35", numeros: %w[34 35] }, { nome: "36-37", numeros: %w[36 37] } ])
    end

    it "shows the corte's own grade once saved" do
      corte = create(:arquivo, :corte, tipo_grade: "pmg")
      create(:tamanho, arquivo: corte, nome: "P", numeros: %w[33 34])
      expect(helper.grade_proposta(corte)).to eq(tipo: "pmg", tamanhos: [ { nome: "P", numeros: %w[33 34] } ])
    end
  end

  describe "#tamanhos_no_campo" do
    it "shows the pair, the numbers of a labelled size, or the name without a type" do
      valores = [ [ "par", "29-30", %w[29 30] ], [ "pmg", "P", %w[33 34] ], [ "pmg", "M", [] ], [ nil, "Size 1", [] ] ]
      expect(valores.map { |tipo, nome, numeros| helper.tamanhos_no_campo(tipo: tipo, nome: nome, numeros: numeros) })
        .to eq([ "29-30", "33-34", "", "Size 1" ])
    end
  end

  # Etapa 2.2 (1/3): paper per printed piece, on the arte page.
  describe "#consumo_de_papel" do
    it "gives pieces per meter and the share of a meter, nil without the file's size" do
      version = create(:arquivo_version)
      ArquivoImageMetadata.create!(arquivo_version: version, width_px: 3000, height_px: 600, dpi: 300)
      arquivo = version.arquivo.tap { |a| a.update!(approved_version: version) }
      expect(helper.consumo_de_papel(arquivo, 1600)).to eq("118,1 por metro · 0,85% do metro")
      expect(helper.consumo_de_papel(create(:arquivo), 1600)).to be_nil
    end
  end

  # Etapa 2.6a: a DTF size's measure on the film, from its file in use.
  describe "#medida_do_arquivo" do
    it "gives width × height in cm, nil without the file's size" do
      version = create(:arquivo_version)
      ArquivoImageMetadata.create!(arquivo_version: version, width_px: 191, height_px: 201, dpi: 300)
      arquivo = version.arquivo.tap { |a| a.update!(approved_version: version) }
      expect(helper.medida_do_arquivo(arquivo)).to eq("1,62 × 1,70 cm")
      expect(helper.medida_do_arquivo(create(:arquivo))).to be_nil
    end
  end

  # Etapa 2.6b1: a DTF size's fit on the film, the turn only for the team;
  # the way it goes first (16/10/2026: turned only when the etiqueta is marked).
  describe "#encaixe_do_arquivo" do
    it "gives the turned fit first when the etiqueta is marked, and says when the marked way doesn't fit" do
      arquivo = build(:arquivo, arte: Arte.new(tipo: "dtf", girar_dtf: true),
                                encaixe_dtf: { "em_pe" => { "por_fileira" => 32, "passo_mm" => 18.52 }, "girada" => { "por_fileira" => 30, "passo_mm" => 17.67 } })
      expect(helper.encaixe_do_arquivo(arquivo, com_girada: true)).to eq("↻ girada: 30 por fileira · 17,67 mm · em pé: 32 por fileira · 18,52 mm")
      expect(helper.encaixe_do_arquivo(arquivo, com_girada: false)).to eq("30 por fileira · 17,67 mm")
      arquivo.encaixe_dtf = { "em_pe" => { "por_fileira" => 32, "passo_mm" => 18.52 }, "girada" => nil }
      expect(helper.encaixe_do_arquivo(arquivo, com_girada: true)).to eq("girada não cabe · em pé: 32 por fileira · 18,52 mm")
      expect(helper.encaixe_do_arquivo(arquivo, com_girada: false)).to eq("não cabe no filme")
    end

    it "gives copies per row and the row's step, both ways or only how it fits" do
      arquivo = build(:arquivo, encaixe_dtf: { "em_pe" => { "por_fileira" => 32, "passo_mm" => 18.52 }, "girada" => { "por_fileira" => 30, "passo_mm" => 17.67 } })
      expect(helper.encaixe_do_arquivo(arquivo, com_girada: true)).to eq("32 por fileira · 18,52 mm · girada: 30 por fileira · 17,67 mm")
      expect(helper.encaixe_do_arquivo(arquivo, com_girada: false)).to eq("32 por fileira · 18,52 mm")
      arquivo.encaixe_dtf = { "em_pe" => nil, "girada" => nil }
      expect(helper.encaixe_do_arquivo(arquivo, com_girada: true)).to eq("não cabe no filme")
      expect(helper.encaixe_do_arquivo(build(:arquivo), com_girada: true)).to be_nil
    end
  end

  describe "#pecas_por_metro_do_tamanho" do
    it "lists pieces per meter on each fitted width, nil while none was computed" do
      expect(helper.pecas_por_metro_do_tamanho(build(:tamanho, metros_por_peca: { "1600" => 0.01551, "1250" => 0.01971 })))
        .to eq("1,25 m: 50,7 peças/m · 1,60 m: 64,5 peças/m")
      expect(helper.pecas_por_metro_do_tamanho(build(:tamanho))).to be_nil
    end
  end
end
