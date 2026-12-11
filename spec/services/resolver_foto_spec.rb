require "rails_helper"

# Etapa 2.14 (3/3b): a photo of a montagem becomes an approved arte.
RSpec.describe ResolverFoto do
  let(:client) { create(:client) }
  let(:molde) { create(:molde, client: client) }
  let(:montagem) { create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "extraida", client: client) }
  let!(:foto) { create(:arquivo, category: "complemento", montagem: montagem, client: client, filename: "foto-01") }
  let(:user) { create(:user) }
  let(:upload) { fixture_file_upload(Rails.root.join("spec/fixtures/files/01.tif").to_s, "image/tiff") }

  def resolver(**mudancas)
    described_class.call(foto, **{ molde: molde, numero: "20", nome: "Bluey Azul", upload: upload, user: user, remote_ip: "10.0.0.1" }.merge(mudancas))
  end

  it "creates the arte with the production file, already approved, and keeps the photo on it" do
    resolucao = resolver

    arte = resolucao.arquivo.arte
    expect(resolucao).to be_ok
    expect(arte.titulo).to include("20", "Bluey Azul")
    expect(arte.estado_aprovacao).to eq(:aprovada)
    expect(foto.reload.foto_da_arte).to eq(arte)
    expect(FotosPendentes.call(Arquivo.all).total).to eq(0)
  end

  it "refuses a missing field and saves nothing" do
    resolucao = resolver(numero: "", upload: nil)

    expect(resolucao.errors).to include("Fill in the número.", "Choose the production file.")
    expect(foto.reload.foto_da_arte_id).to be_nil
    expect(Arte.count).to eq(0)
  end

  it "refuses an arte that already exists (same molde, número and nome)" do
    resolver
    outra = create(:arquivo, category: "complemento", montagem: montagem, client: client, filename: "foto-02")
    resolucao = described_class.call(outra, molde: molde, numero: "20", nome: "bluey azul", upload: upload, user: user, remote_ip: "10.0.0.1")

    expect(resolucao.errors.first).to include("already exists")
    expect(outra.reload.foto_da_arte_id).to be_nil
  end

  it "refuses a photo already resolved" do
    resolver
    expect(resolver.errors.first).to include("not a pending photo")
  end
end
