# The parts the welcome screen links to, in the order a new factory uses them,
# each with a one-line reason (the map, config/mapa.yml, has the page and icon).
# Usage: AtalhosDeBoasVindas::PARTES.each { |id, frase| MapaDoSistema.parte(id) }
module AtalhosDeBoasVindas
  PARTES = {
    cliente: "Comece por quem compra: moldes, artes e pedidos são de um cliente.",
    arte: "Envie os arquivos da estampa; o sistema agrupa, mede e gera as prévias.",
    pedido: "Junte o cliente e a arte num pedido e confirme para entrar na fila.",
    painel: "Veja cada pedido nas etapas e quando fica pronto."
  }.freeze
end
