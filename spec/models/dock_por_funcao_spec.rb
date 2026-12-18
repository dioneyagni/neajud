require "rails_helper"

RSpec.describe DockPorFuncao do
  def dock(niveis: {}, acoes: [])
    contexto = MenuPrincipalContexto.new(niveis: niveis, acoes: acoes)
    menu = MenuPrincipal.new(contexto: contexto, producao: OQueProduzimos.new(%w[calcado]))
    described_class.new(menu: menu, contexto: contexto)
  end

  # Named fake of the controller helpers (see MenuPrincipal's spec).
  class MenuPrincipalContexto
    def initialize(niveis:, acoes:)
      @niveis = niveis
      @acoes = acoes
    end

    def pode?(area, nivel) = (@niveis[area] || 0) >= { ver: 1, editar: 2, excluir: 3 }.fetch(nivel)
    def pode_acao?(acao) = @acoes.include?(acao)
    def dono? = false
    def cliente_final? = false
    def aberto_ao_cliente?(_tipo) = true
  end

  describe "#perfil" do
    it "picks the first perfil the função satisfies" do
      expect(dock(niveis: { pedidos: 3 }, acoes: [ :programar_producao ]).perfil).to eq("PCP")
      expect(dock(niveis: { pedidos: 2 }).perfil).to eq("Atendimento")
      expect(dock(niveis: { pedidos: 1 }, acoes: [ :atualizar_producao ]).perfil).to eq("Produção")
      expect(dock.perfil).to eq("Padrão")
    end
  end

  describe "#atalhos" do
    it "lists the perfil's shortcuts the função can open" do
      chaves = dock(niveis: { pedidos: 2 }).atalhos.map(&:chave)
      expect(chaves).to eq(%w[painel galeria pedidos])
    end

    it "drops the shortcuts the função can't open" do
      expect(dock.atalhos.map(&:chave)).to eq([ "galeria" ])
    end
  end
end
