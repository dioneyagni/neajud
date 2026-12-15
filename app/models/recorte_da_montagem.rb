# Etapa 2.14 (montagem vetorial): one area marked over a montagem's PDF. The
# rectangle is stored as a proportion of the PDF page (0..1, origin at the
# top-left) so it survives any preview size. GeracaoDoRecorte turns it into a
# complemento photo (`foto`) that joins the /pendencias list like an extracted one.
#
# Usage: montagem.recortes.create!(x: 0.1, y: 0.2, largura: 0.3, altura: 0.2).pedir!
class RecorteDaMontagem < ApplicationRecord
  self.table_name = "recortes_da_montagem"

  include GeraUuid

  ESTADOS = %w[gerando pronta falhou].freeze

  belongs_to :arquivo, inverse_of: :recortes
  belongs_to :foto, class_name: "Arquivo", optional: true

  validates :estado, inclusion: { in: ESTADOS }
  validates :x, :y, numericality: { greater_than_or_equal_to: 0, less_than: 1 }
  validates :largura, :altura, numericality: { greater_than: 0, less_than_or_equal_to: 1 }
  validate :cabe_na_pagina

  scope :prontos, -> { where(estado: "pronta") }

  # Queued or running: asked recently enough for the job to still be expected.
  def gerando?
    estado == "gerando" && pedido_em.present? && pedido_em > Arquivo::TAREFA_EM_FILA_EXPIRA.ago
  end

  # Marks it as being made and queues the job (also the "Tentar de novo").
  # Usage: recorte.pedir! # the page shows "Gerando…" until the job ends
  def pedir!
    update_columns(estado: "gerando", pedido_em: Time.current)
    RecorteDaMontagemJob.perform_later(id)
  end

  private

  def cabe_na_pagina
    return if [ x, y, largura, altura ].any?(&:nil?)

    errors.add(:base, "area #{x},#{y} #{largura}×#{altura} leaves the page; expected x+width and y+height up to 1") if x + largura > 1.0001 || y + altura > 1.0001
  end
end
