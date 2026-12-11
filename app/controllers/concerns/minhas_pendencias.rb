# The signed-in person's pendências, for the header's count and the home's
# strip (Etapa 2.13, 3/3). Computed once per request and only when the page
# asks, since it walks the unconfirmed pedidos. The team only: the cliente
# final has his own "Falta para confirmar" and never sees these.
module MinhasPendencias
  extend ActiveSupport::Concern

  included { helper_method :minhas_pendencias, :minhas_fotos_pendentes }

  # Usage: minhas_pendencias&.contagem_de(:minhas) # => 14 · nil for who can't see them
  def minhas_pendencias
    return unless Current.user && !cliente_final? && pode?(:pedidos, :ver)

    @minhas_pendencias ||= PendenciasAbertas.call(visiveis(Pedido).ativos, quem: quem_responde_pela_pendencia)
  end

  # 2.14 (3/3b): the received photos the person answers for, counted with the pedidos' (badge and strip).
  # Usage: minhas_fotos_pendentes # => 3 · 0 when none or not theirs
  def minhas_fotos_pendentes
    return 0 unless Current.user && !cliente_final? && pode?(:pedidos, :ver)

    @minhas_fotos_pendentes ||= FotosPendentes.call(visiveis(Arquivo), quem: quem_responde_pela_pendencia).then { |f| f.minha ? f.total : 0 }
  end

  private

  def quem_responde_pela_pendencia
    QuemRespondePelaPendencia.new(visiveis(ResponsavelDePendencia), Current.user)
  end
end
