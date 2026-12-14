require "rails_helper"
require_relative "../support/montagem_com_pdf"

RSpec.describe RenderizadorDeRecorte do
  include MontagemComPdf

  let(:montagem) { montagem_com_pdf }
  let(:saida) { File.join(Dir.mktmpdir("recorte-spec-"), "r.tif") }

  after { apagar_montagem(montagem) }

  def cor_do_recorte(area)
    described_class.new.call(montagem.pdf_path, area, saida)
    `convert #{Shellwords.escape(saida)} -resize 1x1! -format "%[hex:p{0,0}]" info:`
  end

  it "renders only the left half (red), at 300 dpi, and says the size in pixels" do
    resultado = described_class.new.call(montagem.pdf_path, { x: 0.0, y: 0.0, largura: 0.5, altura: 1.0 }, saida)
    expect(resultado).to eq(largura_px: 417, altura_px: 417)
    expect(`identify -format "%wx%h" #{Shellwords.escape(saida)}`).to eq("417x417")
    expect(cor_do_recorte({ x: 0.0, y: 0.0, largura: 0.5, altura: 1.0 })).to eq("FF0000")
  end

  it "renders only the right half (blue)" do
    expect(cor_do_recorte({ x: 0.5, y: 0.0, largura: 0.5, altura: 1.0 })).to eq("0000FF")
  end

  it "raises with the file and the expectation when the PDF is not readable" do
    File.write(montagem.pdf_path, "not a pdf")
    expect { described_class.new.call(montagem.pdf_path, { x: 0, y: 0, largura: 0.5, altura: 0.5 }, saida) }.to raise_error(RenderizadorDeRecorte::Falha, /unreadable|expected/)
  end
end

RSpec.describe GeracaoDoRecorte do
  include MontagemComPdf

  let(:montagem) { montagem_com_pdf }
  let(:recorte) { montagem.recortes.create!(x: 0.0, y: 0.0, largura: 0.5, altura: 1.0) }

  after { apagar_montagem(montagem) }

  it "saves the area as a complemento photo of the montagem and marks the montagem extracted" do
    described_class.call(recorte)
    foto = recorte.reload.foto
    expect([ recorte.estado, foto.category, foto.montagem_id, montagem.reload.extracao_estado ]).to eq([ "pronta", "complemento", montagem.id, "extraida" ])
    expect(foto.filename).to eq("#{montagem.filename}-area-01")
  end

  it "numbers the photos in the order they are made" do
    outro = montagem.recortes.create!(x: 0.5, y: 0.0, largura: 0.5, altura: 1.0)
    [ recorte, outro ].each { |r| described_class.call(r) }
    expect(outro.reload.foto.filename).to end_with("-area-02")
  end

  it "refuses a montagem whose PDF is not ready, naming it" do
    montagem.update!(pdf_estado: "falhou")
    expect { described_class.call(recorte) }.to raise_error(/PDF of montagem #{montagem.uuid} not ready/)
  end
end

RSpec.describe RecorteDaMontagemJob do
  include MontagemComPdf

  let(:montagem) { montagem_com_pdf }
  let(:recorte) { montagem.recortes.create!(x: 0.0, y: 0.0, largura: 0.5, altura: 1.0) }

  after { apagar_montagem(montagem) }

  it "marks the area falhou and logs one line with its uuid when the render fails" do
    renderizador = instance_double(RenderizadorDeRecorte)
    allow(renderizador).to receive(:call).and_raise(RenderizadorDeRecorte::Falha, "gs exited 1")
    expect(Rails.logger).to receive(:error).with(/failed recorte #{recorte.uuid}: RenderizadorDeRecorte::Falha: gs exited 1/)
    described_class.perform_now(recorte.id, renderizador: renderizador)
    expect(recorte.reload.estado).to eq("falhou")
  end

  it "makes the photo when asked through pedir! (jobs run inline in RSpec)" do
    recorte.pedir!
    expect(recorte.reload.estado).to eq("pronta")
  end
end

RSpec.describe RecorteDaMontagem do
  let(:montagem) { create(:arquivo, extension: "cdr", category: "complemento") }

  it "accepts an area inside the page and refuses one that leaves it, with the numbers" do
    expect(montagem.recortes.build(x: 0.1, y: 0.1, largura: 0.5, altura: 0.5)).to be_valid
    fora = montagem.recortes.build(x: 0.8, y: 0.1, largura: 0.5, altura: 0.5)
    expect(fora).not_to be_valid
    expect(fora.errors.full_messages.join).to include("0.8,0.1 0.5×0.5")
  end

  it "keeps 'gerando' only while the job is still expected" do
    recente = montagem.recortes.create!(x: 0, y: 0, largura: 0.5, altura: 0.5, estado: "gerando", pedido_em: 1.minute.ago)
    velho = montagem.recortes.create!(x: 0, y: 0, largura: 0.5, altura: 0.5, estado: "gerando", pedido_em: 1.hour.ago)
    expect([ recente.gerando?, velho.gerando?, montagem.gerando_recortes? ]).to eq([ true, false, true ])
  end
end

RSpec.describe FotosPendentes do
  include MontagemComPdf

  it "takes a montagem that gave no photos off the list once one of its areas is ready" do
    montagem = create(:arquivo, extension: "cdr", category: "complemento", extracao_estado: "sem_fotos")
    expect(described_class.call(Arquivo.all).sem_extracao).to eq([ montagem ])
    montagem.recortes.create!(x: 0, y: 0, largura: 0.5, altura: 0.5, estado: "pronta")
    expect(described_class.call(Arquivo.all).sem_extracao).to be_empty
  end
end
