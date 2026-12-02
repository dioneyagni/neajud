require "rails_helper"

# Primeiros passos 2/6b (Q1a): what stops a kind being turned off.
RSpec.describe EmAbertoDoTipo do
  def pedido_de(tipo_da_arte, status: "rascunho")
    arquivo = create(:arquivo, arte: Arte.create!(tipo: tipo_da_arte), client: create(:client))
    create(:item_pedido, arquivo: arquivo, pedido: create(:pedido, status: status, tipo: Pedido.tipo_para(arquivo.arte)))
    arquivo.arte
  end

  describe ".pedidos" do
    it "counts the open pedidos with an arte of the kind, not the delivered, trashed or empty ones" do
      pedido_de("dtf")
      pedido_de("dtf", status: "entregue")
      create(:pedido, tipo: "dtf")
      pedido_de("calcado", status: "em_producao")
      expect([ described_class.pedidos("dtf").count, described_class.pedidos("calcado").count, described_class.pedidos("corrida").count ]).to eq([ 1, 1, 0 ])
    end
  end

  describe ".motivo" do
    it "names the open pedidos, nil when there is none" do
      pedido_de("corrida")
      pedido = Pedido.last
      expect([ described_class.motivo("corrida"), described_class.motivo("dtf") ]).to eq([ "1 pedido aberto (##{pedido.uuid.first(8)})", nil ])
    end

    it "adds the ordens de dublagem generated, for the dublagem" do
      allow(OrdemDublagem).to receive(:geradas).and_return(instance_double(ActiveRecord::Relation, count: 2))
      expect(described_class.motivo("dublagem")).to eq("2 ordens de dublagem abertas")
    end
  end
end
