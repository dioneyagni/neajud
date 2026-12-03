# The guided tour over the sample data (Primeiros passos 5/6b, decided
# 03/12/2026: Q7a softened to a tour — the sample already exists, the balloons
# walk through the real pages and the person clicks Próximo; nothing is typed
# into forms). One balloon per part of the map; a part the person may not open
# is skipped.
#
# Usage: PasseioDoExemplo::PASSOS.first # => { parte: :cliente, texto: "..." }
module PasseioDoExemplo
  PASSOS = [
    { parte: :cliente, texto: "Tudo começa num cliente: moldes, artes e pedidos são dele. O \"Cliente de exemplo\" já está aqui." },
    { parte: :arte, texto: "As artes ficam agrupadas por cliente. O sistema mede cada arquivo e gera as prévias." },
    { parte: :pedido, texto: "O pedido junta o cliente e a arte. Há um em cada etapa: rascunho, confirmado, em produção e entregue." },
    { parte: :painel, texto: "O Painel mostra cada pedido nas etapas e quando fica pronto. É por aqui que a fábrica se acompanha." }
  ].freeze

  # How long the waiting page polls for the job (2 s apart) before giving up.
  TENTATIVAS_DA_ESPERA = 45
end
