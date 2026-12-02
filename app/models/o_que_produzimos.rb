# What the factory produces (Primeiros passos 2/6b, decided 20/11/2026,
# Q1a): the kinds of config/assistente.yml marked in the wizard or in
# Parâmetros › Empresa. A kind left out disappears from the menus, the
# kinds of arte and of pedido and the Parameters; its records stay, and
# marking it again brings everything back. Not answered yet = everything.
#
# Usage: OQueProduzimos.atual.produz?("dtf")      # => false
#        OQueProduzimos.atual.tipos_de_pedido     # => ["calcado", "tecido"]
class OQueProduzimos
  TECIDOS = %w[corrida cor_lisa].freeze

  def self.atual
    new(Empresa.atual&.tipos_produzidos)
  end

  def initialize(chaves)
    @chaves = chaves || ConteudoDoAssistente.tipos.keys
  end

  attr_reader :chaves

  # Any of them? Usage: produz?("corrida", "cor_lisa")
  def produz?(*quais)
    (chaves & quais.map(&:to_s)).any?
  end

  # The tecido pedido and its prices: a corrida or a cor lisa.
  def tecido?
    produz?(*TECIDOS)
  end

  # Of Pedido::TIPOS.
  def tipos_de_pedido
    Pedido::TIPOS.select { |tipo| tipo == "tecido" ? tecido? : produz?(tipo) }
  end

  # The kinds of arte offered, with their names; `mais` keeps the one a
  # record already has. Usage: tipos_de_arte(mais: arte.tipo)
  def tipos_de_arte(mais: nil)
    TipoDaArte::ROTULOS.select { |tipo, _| produz?(tipo) || tipo == mais }
  end

  # A new file's arte when nobody said its kind: the first one produced
  # (calçado for a factory that only does dublagem).
  def primeiro_tipo_de_arte
    tipos_de_arte.keys.first || "calcado"
  end

  # The machine trabalhos of what is produced (TrabalhosDeMaquina).
  def trabalhos
    ConteudoDoAssistente.trabalhos_de(chaves)
  end

  # A stage of a pedido type: the tecido's Dublagem ones only with dublagem.
  def etapa?(tipo, etapa)
    return false unless tipos_de_pedido.include?(tipo.to_s)

    !etapa.to_s.start_with?("dublagem") || produz?("dublagem")
  end
end
