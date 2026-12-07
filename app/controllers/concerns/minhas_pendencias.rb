# The signed-in person's pendências, for the header's count and the home's
# strip (Etapa 2.13, 3/3). Computed once per request and only when the page
# asks, since it walks the unconfirmed pedidos. The team only: the cliente
# final has his own "Falta para confirmar" and never sees these.
module MinhasPendencias
  extend ActiveSupport::Concern

  included { helper_method :minhas_pendencias }

  # Usage: minhas_pendencias&.contagem_de(:minhas) # => 14 · nil for who can't see them
  def minhas_pendencias
    return unless Current.user && !cliente_final? && pode?(:pedidos, :ver)

    @minhas_pendencias ||= PendenciasAbertas.call(visiveis(Pedido).ativos, quem: quem_responde_pela_pendencia)
  end

  private

  def quem_responde_pela_pendencia
    QuemRespondePelaPendencia.new(visiveis(ResponsavelDePendencia), Current.user)
  end
end
