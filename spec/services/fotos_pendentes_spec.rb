require "rails_helper"

# Etapa 2.14 (3/3a): the photos of the extracted montagens, by montagem.
RSpec.describe FotosPendentes do
  let(:client) { create(:client) }
  let!(:montagem) { create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "extraida", client: client, filename: "montagem") }
  let!(:foto_a) { create(:arquivo, category: "complemento", montagem: montagem, client: client, filename: "foto-01") }
  let!(:foto_b) { create(:arquivo, category: "complemento", montagem: montagem, client: client, filename: "foto-02") }

  it "groups the live photos of an extracted montagem under it" do
    resultado = described_class.call(Arquivo.all)

    expect(resultado.grupos.map { |g| [ g.montagem, g.fotos ] }).to eq([ [ montagem, [ foto_a, foto_b ] ] ])
    expect(resultado.total).to eq(2)
  end

  it "leaves out trashed photos and the photos of a montagem not extracted (that one is a pendência of its own)" do
    foto_b.excluir!(changed_by: "10.0.0.1")
    pendente = create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "sem_fotos", client: client)
    create(:arquivo, category: "complemento", montagem: pendente, client: client)

    resultado = described_class.call(Arquivo.all)

    expect(resultado.grupos.sum { |g| g.fotos.size }).to eq(1)
    expect(resultado.sem_extracao).to eq([ pendente ])
  end

  it "lists the montagens that do not extract and counts each as one pendência (3/3b3)" do
    vazia = create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "sem_fotos", client: client)
    falhou = create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "falhou", client: client)

    resultado = described_class.call(Arquivo.all)

    expect(resultado.sem_extracao).to contain_exactly(vazia, falhou)
    expect(resultado.total).to eq(4)
  end

  it "does not read what is outside the given scope" do
    expect(described_class.call(Arquivo.where(client_id: create(:client).id)).grupos).to eq([])
  end

  describe "with a responsável" do
    let(:designer) { create(:funcao, nome: "Designer") }
    let(:ana) { create(:vinculo, funcao: designer).user }

    def chamar = described_class.call(Arquivo.all, quem: QuemRespondePelaPendencia.new(ResponsavelDePendencia.all, ana))

    it "is sem responsável until the área has a função, then it is the função's people" do
      expect(chamar).to have_attributes(responsavel: "sem responsável", minha: false, sem_responsavel: true)
      expect([ chamar.visivel?(ver: :minhas), chamar.visivel?(ver: :sem_responsavel) ]).to eq([ false, true ])

      ResponsavelDePendencia.create!(area: "arquivo_recebido", funcao: designer)

      expect(chamar).to have_attributes(responsavel: "Designer", minha: true, sem_responsavel: false)
      expect([ chamar.visivel?(ver: :minhas), chamar.visivel?(ver: :sem_responsavel) ]).to eq([ true, false ])
    end

    it "is hidden under another área's filter and shown under its own" do
      expect([ chamar.visivel?(area: :preco), chamar.visivel?(area: :arquivo_recebido), chamar.visivel? ]).to eq([ false, true, true ])
    end
  end
end
