require "rails_helper"

# Primeiros passos 4/6a: the sample data of a DTF factory is as valid as one a
# person makes — real files, confirmed, in production, delivered.
RSpec.describe CriarExemplo do
  let(:autoria) { { changed_by: "127.0.0.1", user: nil } }

  before { Empresa.atual || create(:empresa) }

  def criar(tipos)
    described_class.call(autoria: autoria, produzimos: OQueProduzimos.new(tipos))
  end

  it "creates a marked client, an etiqueta in two sizes and a pedido per stage for DTF" do
    expect(criar(%w[dtf])).to eq(:criado)
    expect(Client.where(exemplo: true).count).to eq(1)
    expect(Arquivo.where(exemplo: true).pluck(:tamanho_rotulo)).to contain_exactly("P", "M")
    expect(Pedido.where(exemplo: true).order(:id).pluck(:status)).to eq(%w[rascunho confirmado em_producao entregue])
  end

  it "does nothing while a sample exists" do
    criar(%w[dtf])
    expect { criar(%w[dtf]) }.not_to change(Pedido, :count)
    expect(criar(%w[dtf])).to eq(:ja_existe)
  end

  it "creates nothing for a kind it has no sample of" do
    criar(%w[dtf])
    expect(Pedido.where(exemplo: true).pluck(:tipo).uniq).to eq(%w[dtf])
    ExemploDaEmpresa.apagar!(**autoria)
    expect { criar(%w[calcado]) }.not_to change(Pedido, :count)
  end
end
