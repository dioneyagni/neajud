# Confirms a DTF or tecido draft (Etapa 2.6b1 D4, 2.7a): never split by
# client. A DTF's fit and prices are written (2.6c), so a later version, film
# or price change never moves what was confirmed; a tecido's prices too (2.7b).
# Extracted from ConfirmacaoDoPedido (Primeiros passos 4/6a) so the sample
# data confirms its pedidos the way the screen does. The blocks are checked
# by the caller (Pedido#bloqueios_confirmacao); stock out stays there too.
#
# Usage: ConfirmarPedidoSemCorte.call(pedido) # => pedido, now "confirmado"
class ConfirmarPedidoSemCorte
  def self.call(pedido)
    new(pedido).call
  end

  def initialize(pedido)
    @pedido = pedido
  end

  def call
    Pedido.transaction do
      gravar_valores
      @pedido.gravar_dono_do_tecido!
      @pedido.update!(status: "confirmado")
    end
    # Etapa 2.6b2: the files the fit turned, for the RIP.
    preparar_arquivos_do_rip if @pedido.dtf?
    @pedido
  end

  private

  def gravar_valores
    if @pedido.dtf?
      EncaixeDoPedidoDtf.gravar!(@pedido)
      # Etapa 2.6c: the prices too, read on the fit just written.
      ValoresDoPedidoDtf.gravar!(@pedido.reload)
    end
    # Etapa 2.7b: each tecido item's starting and charged prices.
    ValoresDoPedidoTecido.gravar!(@pedido) if @pedido.tecido?
  end

  def preparar_arquivos_do_rip
    LinhasDeProducao.call(@pedido, EtapasProducao.etapa("dtf", "impressao")).each { |linha| ArquivoDtfParaRip.new(linha).preparar! }
  end
end
