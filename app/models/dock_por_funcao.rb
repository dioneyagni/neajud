# The phone's bottom bar (reestilização PR 1b): the shortcuts of the first
# perfil of config/navegacao.yml that the person's função satisfies, kept
# only if the função can open them (they come from MenuPrincipal).
#
# Usage: DockPorFuncao.new(menu: menu, contexto: self).atalhos
#        # => [#<Item chave: "painel", …>, #<Item chave: "galeria", …>]
class DockPorFuncao
  PERFIS = YAML.load_file(Rails.root.join("config/navegacao.yml")).fetch("perfis").freeze

  def initialize(menu:, contexto:)
    @menu = menu
    @contexto = contexto
  end

  # Usage: dock.perfil # => "Atendimento"
  def perfil
    PERFIS.find { |perfil| vale?(perfil.fetch("quando")) }.fetch("nome")
  end

  def atalhos
    chaves = PERFIS.find { |perfil| perfil["nome"] == self.perfil }.fetch("atalhos")
    chaves.filter_map { |chave| @menu.item(chave) }
  end

  private

  def vale?(condicao)
    return true if condicao == "sempre"

    tipo, nome = condicao.split(":", 2)
    raise ArgumentError, "invalid quando #{condicao.inspect}; expected \"sempre\", \"acao:<ação>\" or \"<área>:<nível>\"" if nome.nil?

    tipo == "acao" ? @contexto.pode_acao?(nome.to_sym) : @contexto.pode?(tipo.to_sym, nome.to_sym)
  end
end
