require "rails_helper"

# Etapa 2.13 (1/3): the pendências of the unconfirmed pedidos, computed, by
# pedido and área. Nothing is stored.
RSpec.describe PendenciasAbertas do
  let!(:sem_cliente) { create(:pedido, tipo: "dtf") }
  let!(:pronto) { create(:pedido) }
  let!(:confirmado) { create(:pedido, tipo: "dtf", status: "confirmado") }

  it "lists only the unconfirmed pedidos that have something pending" do
    resultado = described_class.call(Pedido.all)

    expect(resultado.grupos.map(&:pedido)).to eq([ sem_cliente ])
    expect(resultado.grupos.first.pendencias.map { |p| [ p.area, p.bloqueio.tipo ] }).to eq([ [ :cliente, :pedido_sem_cliente ] ])
  end

  it "counts by área and filters by one" do
    resultado = described_class.call(Pedido.all)

    expect([ resultado.total, resultado.pedidos_com_pendencia, resultado.contagem(:cliente), resultado.contagem(:preco) ]).to eq([ 1, 1, 1, 0 ])
    expect(described_class.call(Pedido.all, area: :preco).grupos).to eq([])
    expect(described_class.call(Pedido.all, area: :cliente).grupos.size).to eq(1)
  end

  it "closes by itself when the pedido resolves" do
    sem_cliente.update!(client: create(:client))

    expect(described_class.call(Pedido.all).grupos).to eq([])
  end

  describe "with a responsável (2/3)" do
    let(:atendimento) { create(:funcao, nome: "Atendimento") }
    let(:ana) { create(:vinculo, funcao: atendimento).user }

    def chamar(**opcoes) = described_class.call(Pedido.all, quem: QuemRespondePelaPendencia.new(ResponsavelDePendencia.all, ana), **opcoes)

    it "marks each pendência with its responsável and filters Minhas / Sem responsável" do
      expect(chamar.grupos.first.pendencias.first).to have_attributes(responsavel: "sem responsável", minha: false, sem_responsavel: true)
      expect(chamar(ver: :minhas).grupos).to eq([])
      expect(chamar(ver: :sem_responsavel).total).to eq(1)

      ResponsavelDePendencia.create!(area: "cliente", funcao: atendimento)
      expect(chamar(ver: :minhas).grupos.size).to eq(1)
      expect(chamar(ver: :sem_responsavel).grupos).to eq([])
      expect(chamar.contagem_de(:minhas)).to eq(1)
    end
  end

  it "has an área for every type any bloqueio source can emit" do
    emitidos = Dir["app/services/pedido_bloqueios*.rb", "app/services/bloqueios_do_cliente_do_pedido.rb"].flat_map { |f| File.read(f).scan(/\btipo: :(\w+)|\bbloqueio\(:(\w+)|^\s+\w+: \[ :(\w+),/).flatten.compact }.uniq

    expect(emitidos.map(&:to_sym) - described_class::AREAS.values.flatten).to eq([])
  end

  it "raises naming a type with no área" do
    expect { described_class.area_do(:novo) }.to raise_error(ArgumentError, /:novo.*no área/)
  end
end
