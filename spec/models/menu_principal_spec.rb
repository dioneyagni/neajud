require "rails_helper"

RSpec.describe MenuPrincipal do
  # Named fake of the controller helpers the menu asks.
  class ContextoFalso
    def initialize(niveis: {}, acoes: [], dono: false, cliente: false, abertos: true)
      @niveis = niveis
      @acoes = acoes
      @dono = dono
      @cliente = cliente
      @abertos = abertos
    end

    def pode?(area, nivel)
      (@niveis[area] || 0) >= { ver: 1, editar: 2, excluir: 3 }.fetch(nivel)
    end

    def pode_acao?(acao) = @acoes.include?(acao)
    def dono? = @dono
    def cliente_final? = @cliente
    def aberto_ao_cliente?(_tipo) = @abertos
  end

  def menu(producao: %w[calcado cor_lisa corrida], **contexto)
    described_class.new(contexto: ContextoFalso.new(**contexto), producao: OQueProduzimos.new(producao))
  end

  describe "#grupos" do
    it "gives the dono every group, Hoje first" do
      grupos = menu(niveis: { pedidos: 3, clientes: 3, artes: 3, catalogo: 3, estoque: 3, lixeira: 3 }, dono: true, acoes: [ :gerenciar_usuarios ]).grupos
      expect(grupos.map(&:rotulo)).to eq([ "Hoje", "Artes", "Pedidos", "Cadastros", "Materiais", "Administração" ])
    end

    it "leaves out the groups the função can't open, keeping the Galeria" do
      grupos = menu(niveis: {}).grupos
      expect(grupos.map(&:chave)).to eq([ "artes" ])
      expect(grupos.first.itens.map(&:chave)).to eq([ "galeria" ])
    end

    it "hides the catálogo when the factory doesn't make calçado" do
      itens = menu(producao: %w[dtf], niveis: { catalogo: 3 }).grupos.flat_map(&:itens).map(&:chave)
      expect(itens).not_to include("modelos", "pecas", "moldes")
    end

    it "gives a cliente final no Pendências and no estoque tools of the team" do
      itens = menu(niveis: { pedidos: 2, estoque: 1 }, cliente: true).grupos.flat_map(&:itens).map(&:chave)
      expect(itens).to include("painel", "pedidos", "materiais")
      expect(itens).not_to include("pendencias", "dublagens", "rede")
    end
  end

  describe "#item" do
    it "finds an item by chave and answers nil when the função can't open it" do
      expect(menu(niveis: { pedidos: 1 }).item("painel").caminho).to eq("/painel")
      expect(menu(niveis: {}).item("painel")).to be_nil
    end
  end
end
