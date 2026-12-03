# The sample data (Primeiros passos 3/6): the records marked `exemplo`, which
# a person may hide and the dono may erase. Reads here are deliberately
# outside Visibilidade — it hides exactly these rows — so callers must be the
# team (a cliente final never reaches the banner or the erase).
#
# Usage: ExemploDaEmpresa.existe?            # => true while any sample remains
#        ExemploDaEmpresa.apagar!(**autoria) # => number of records trashed
class ExemploDaEmpresa
  MODELOS = [ Pedido, Arquivo, Molde, Construcao, Client ].freeze

  def self.existe?
    MODELOS.any? { |modelo| modelo.ativos.exists?(exemplo: true) }
  end

  # Logical deletion, no cascade (AGENTS.md): each marked record is trashed
  # and can be restored from the Lixeira.
  def self.apagar!(**autoria)
    MODELOS.sum do |modelo|
      modelo.ativos.where(exemplo: true).to_a.each { |registro| registro.excluir!(**autoria) }.size
    end
  end
end
