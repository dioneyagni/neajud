# Confirms a calçado draft whose artes all belong to one client (Etapa 1.2,
# 2.4): writes each ordered number's price per pair and the fabric's owner,
# then the pedido is "confirmado" for that client. Extracted from
# ConfirmacaoDoPedido (Primeiros passos 4/6c) so the sample data confirms the
# way the screen does; the split by several clients stays in the controller.
# The blocks are checked by the caller (Pedido#bloqueios_confirmacao).
#
# Usage: ConfirmarPedidoCalcado.call(pedido, client_id: pedido.itens_pedido.first.arquivo.client_id) # => pedido
class ConfirmarPedidoCalcado
  def self.call(pedido, client_id: nil)
    new(pedido, client_id).call
  end

  def initialize(pedido, client_id)
    @pedido = pedido
    @client_id = client_id || pedido.client_id
  end

  def call
    @pedido.gravar_precos!
    @pedido.gravar_dono_do_tecido!
    @pedido.update!(status: "confirmado", client_id: @client_id)
    @pedido
  end
end
