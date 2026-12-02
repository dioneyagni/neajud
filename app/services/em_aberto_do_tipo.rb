# What is still open of a kind the factory produces (Primeiros passos 2/6b,
# Q1a): the pedidos not delivered that have it — an empty draft has no kind
# yet — and, for the dublagem, the ordens de dublagem generated. A kind with
# something open can't be turned off.
#
# Usage: EmAbertoDoTipo.pedidos("dtf").count          # => 3
#        EmAbertoDoTipo.motivo("corrida")             # => "2 pedidos abertos (#c81e2a07, #91be0d3f)", nil when none
class EmAbertoDoTipo
  NOMEADOS = 5

  def self.pedidos(chave, escopo: Pedido.all)
    abertos = escopo.ativos.where(status: Pedido::ANTES_DA_CONFIRMACAO + Pedido::EM_PRODUCAO)
    abertos.where(id: itens(chave.to_s).select(:pedido_id))
  end

  def self.motivo(chave)
    partes = [ texto_dos_pedidos(pedidos(chave).order(:created_at).to_a), (texto_das_ordens if chave.to_s == "dublagem") ]
    partes.compact.join(" e ").presence
  end

  def self.itens(chave)
    return ItemPedido.where.not(construcao_id: nil) if chave == "dublagem"

    ItemPedido.where(arte_id: Arte.where(tipo: chave).select(:id))
  end

  def self.texto_dos_pedidos(pedidos)
    return if pedidos.empty?

    nomes = pedidos.first(NOMEADOS).map { |pedido| "##{pedido.uuid.first(8)}" }
    nomes << "…" if pedidos.size > NOMEADOS
    "#{pedidos.size} #{pedidos.one? ? "pedido aberto" : "pedidos abertos"} (#{nomes.join(", ")})"
  end

  def self.texto_das_ordens
    total = OrdemDublagem.geradas.count
    "#{total} #{total == 1 ? "ordem de dublagem aberta" : "ordens de dublagem abertas"}" if total.positive?
  end
  private_class_method :itens, :texto_dos_pedidos, :texto_das_ordens
end
