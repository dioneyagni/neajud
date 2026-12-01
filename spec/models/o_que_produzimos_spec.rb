require "rails_helper"

# Primeiros passos 2/6b (decided 20/11/2026, Q1a): what the factory produces
# decides the kinds of arte and of pedido, the machine trabalhos and the
# stages the screens offer. Not answered yet = everything.
RSpec.describe OQueProduzimos do
  describe "#produz?" do
    it "takes everything while the wizard has not answered" do
      expect(described_class.new(nil).produz?("dublagem", "dtf")).to be(true)
    end

    it "takes any of the kinds asked" do
      producao = described_class.new(%w[dtf])
      expect([ producao.produz?("calcado"), producao.produz?("calcado", "dtf") ]).to eq([ false, true ])
    end
  end

  describe "#tipos_de_pedido and #tecido?" do
    it "turns corrida and cor lisa into the tecido pedido" do
      expect([ described_class.new(%w[cor_lisa]).tipos_de_pedido, described_class.new(%w[dublagem]).tipos_de_pedido,
               described_class.new(%w[calcado dtf]).tecido? ]).to eq([ %w[tecido], [], false ])
    end
  end

  describe "#tipos_de_arte" do
    it "lists the kinds produced and the one a record already has" do
      producao = described_class.new(%w[dtf])
      expect([ producao.tipos_de_arte.keys, producao.tipos_de_arte(mais: "calcado").keys ]).to eq([ %w[dtf], %w[calcado dtf] ])
    end
  end

  describe "#primeiro_tipo_de_arte" do
    it "is the first produced, calçado when none is a kind of arte" do
      expect([ described_class.new(%w[corrida dtf]).primeiro_tipo_de_arte, described_class.new(%w[dublagem]).primeiro_tipo_de_arte ]).to eq(%w[dtf calcado])
    end
  end

  describe "#trabalhos" do
    it "are those of the kinds produced" do
      expect(described_class.new(%w[dtf]).trabalhos).to eq(%w[impressao_dtf corte_dtf])
    end
  end

  describe "#etapa?" do
    it "leaves out the stages of a kind not produced, and the Dublagem ones without dublagem" do
      producao = described_class.new(%w[corrida])
      expect([ producao.etapa?("tecido", "calandra"), producao.etapa?("tecido", "dublagem_final"), producao.etapa?("dtf", "impressao") ]).to eq([ true, false, false ])
    end
  end

  describe ".atual" do
    it "follows the empresa" do
      create(:empresa, tipos_produzidos: %w[dtf])
      expect(described_class.atual.chaves).to eq(%w[dtf])
    end
  end
end
