require "rails_helper"

# Etapa 2.14 (3/3b): a photo linked to an arte that already exists.
RSpec.describe LigarFotoAArte do
  let(:montagem) { create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "extraida") }
  let!(:foto) { create(:arquivo, category: "complemento", montagem: montagem, filename: "foto-01") }
  let!(:arte) { create(:arquivo) }

  it "makes the photo the foto do tênis of the arte and leaves its approval alone" do
    expect(described_class.call(foto, arte)).to eq([])

    expect(foto.reload.foto_da_arte).to eq(arte.arte)
    expect(arte.arte.estado_aprovacao).to eq(:nao_enviada)
    expect(arte.arte.projetos_do_tenis).to eq([ foto ])
    expect(FotosPendentes.call(Arquivo.all).total).to eq(0)
  end

  it "refuses without an arte, or with a corte, and keeps the photo pending" do
    corte = create(:arquivo, :corte)

    expect(described_class.call(foto, nil)).to eq([ "Choose the arte." ])
    expect(described_class.call(foto, corte).first).to include("is not an arte")
    expect(foto.reload.foto_da_arte_id).to be_nil
  end

  it "refuses a photo already resolved" do
    described_class.call(foto, arte)
    expect(described_class.call(foto, arte).first).to include("not a pending photo")
  end
end
