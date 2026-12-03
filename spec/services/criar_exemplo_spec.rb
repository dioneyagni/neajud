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

  # CI of #243: queued as well as processed by the builder, a file was
  # processed twice at once and the job failed on its metadata.
  it "processes each file once: the builder does it, the queue is never asked to" do
    ActiveJob::Base.queue_adapter = :test
    criar(%w[dtf])
    expect(ActiveJob::Base.queue_adapter.enqueued_jobs.map { |job| job[:job] }).not_to include(ArquivoProcessingJob)
    expect(Arquivo.where(exemplo: true).map { |arquivo| arquivo.approved_version.reload.status }.uniq).to eq(%w[processed])
  ensure
    ActiveJob::Base.queue_adapter = :inline
  end

  it "does nothing while a sample exists" do
    criar(%w[dtf])
    expect { criar(%w[dtf]) }.not_to change(Pedido, :count)
    expect(criar(%w[dtf])).to eq(:ja_existe)
  end

  it "creates nothing, not even the client, when no kind is produced" do
    expect(criar([])).to eq(:nada_a_criar)
    expect(Client.where(exemplo: true)).to be_empty
  end

  it "can be made again after the dono erased it" do
    criar(%w[dtf])
    ExemploDaEmpresa.apagar!(**autoria)
    expect(criar(%w[dtf])).to eq(:criado)
    expect(Client.where(exemplo: true, deleted_at: nil).pluck(:name)).to eq([ "Cliente de exemplo 2" ])
  end
end

RSpec.describe CriarExemplo, "tecido" do
  before { Empresa.atual || create(:empresa) }

  it "creates a corrida and a cor lisa and a tecido pedido per stage" do
    described_class.call(autoria: { changed_by: "127.0.0.1", user: nil }, produzimos: OQueProduzimos.new(%w[corrida]))
    expect(Arte.where(id: Arquivo.where(exemplo: true).select(:arte_id)).pluck(:tipo)).to contain_exactly("corrida", "cor_lisa")
    expect(Pedido.where(exemplo: true, tipo: "tecido").order(:id).pluck(:status)).to eq(%w[rascunho confirmado em_producao entregue])
  end

  it "creates the DTF and the tecido samples together for the same client" do
    described_class.call(autoria: { changed_by: "127.0.0.1", user: nil }, produzimos: OQueProduzimos.new(%w[dtf cor_lisa]))
    expect(Client.where(exemplo: true).count).to eq(1)
    expect(Pedido.where(exemplo: true).group(:tipo).count).to eq("dtf" => 4, "tecido" => 4)
  end

  it "raises the meters to the dono's minimum per item, so the sample can be confirmed" do
    Empresa.atual.update!(metragem_minima_tecido: 10)
    described_class.call(autoria: { changed_by: "127.0.0.1", user: nil }, produzimos: OQueProduzimos.new(%w[corrida]))
    expect(Pedido.where(exemplo: true).order(:id).last.status).to eq("entregue")
    expect(ItemPedido.where(pedido: Pedido.where(exemplo: true)).minimum(:metros)).to eq(10)
  end
end

RSpec.describe CriarExemplo, "calçado" do
  before do
    Empresa.atual || create(:empresa)
    create(:modelo)
  end

  it "creates a molde with two cortes, one arte per part and a calçado pedido per stage" do
    described_class.call(autoria: { changed_by: "127.0.0.1", user: nil }, produzimos: OQueProduzimos.new(%w[calcado]))
    expect(Molde.where(exemplo: true).count).to eq(1)
    expect(Arquivo.where(exemplo: true, category: "corte").pluck(:organized)).to eq([ true, true ])
    expect(Pedido.where(exemplo: true).order(:id).pluck(:status)).to eq(%w[rascunho confirmado em_producao entregue])
  end
end

RSpec.describe CriarExemplo, "dublagem" do
  before { Empresa.atual || create(:empresa) }

  it "creates a construção, its done ordem and a dubbed tecido pedido per stage, and can be made again" do
    produzimos = OQueProduzimos.new(%w[dublagem])
    autoria = { changed_by: "127.0.0.1", user: nil }
    described_class.call(autoria: autoria, produzimos: produzimos)
    expect(Construcao.where(exemplo: true).count).to eq(1)
    expect(OrdemDublagem.pluck(:status)).to eq(%w[feita])
    expect(Pedido.where(exemplo: true).order(:id).pluck(:status)).to eq(%w[rascunho confirmado em_producao entregue])
    expect(ItemPedido.where(pedido: Pedido.where(exemplo: true)).pluck(:construcao_id).uniq).to eq([ Construcao.find_by(exemplo: true).id ])
  end

  it "makes the dublagem sample again after it was erased" do
    produzimos = OQueProduzimos.new(%w[dublagem])
    autoria = { changed_by: "127.0.0.1", user: nil }
    described_class.call(autoria: autoria, produzimos: produzimos)
    ExemploDaEmpresa.apagar!(**autoria)
    expect(described_class.call(autoria: autoria, produzimos: produzimos)).to eq(:criado)
    expect(Pedido.where(exemplo: true, deleted_at: nil).pluck(:status).sort).to eq(%w[confirmado em_producao entregue rascunho])
  end
end
