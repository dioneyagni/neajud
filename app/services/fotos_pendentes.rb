# Etapa 2.14 (3/3a): the photos extracted from a montagem that nobody resolved
# yet, grouped by the montagem (the arquivo recebido), not by pedido. Read only:
# computed, nothing stored. Until it is resolved (3/3b), every
# live photo of an extracted montagem is pending; DispensasDeFoto sends a
# leftover photo, or a montagem that does not extract, to the trash.
#
# `arquivos` must already be the signed-in person's `visiveis(Arquivo)`.
#
# Usage: FotosPendentes.call(visiveis(Arquivo), quem: quem).total # => 8
#        FotosPendentes.call(arquivos).grupos.map { |g| g.montagem.uuid }
class FotosPendentes
  AREA = :arquivo_recebido

  Grupo = Struct.new(:montagem, :fotos, keyword_init: true)

  # responsavel: the área's label; minha: it is the viewer's (QuemRespondePelaPendencia).
  # sem_extracao: the montagens that gave no photos ("sem_fotos") or failed ("falhou"), each one pending
  # until someone dispenses it (3/3b3).
  Resultado = Struct.new(:grupos, :sem_extracao, :responsavel, :minha, :sem_responsavel, keyword_init: true) do
    def total = grupos.sum { |g| g.fotos.size } + sem_extracao.size

    # Whether the page shows this block under the área and visão filters.
    # Usage: resultado.visivel?(area: nil, ver: :minhas) # => true when the viewer answers for it
    def visivel?(area: nil, ver: nil)
      return false if area && area != AREA

      { nil => true, minhas: minha, sem_responsavel: sem_responsavel }.fetch(ver)
    end
  end

  def self.call(arquivos, quem: nil)
    new(arquivos, quem).call
  end

  def initialize(arquivos, quem)
    @arquivos = arquivos
    @quem = quem
  end

  def call
    Resultado.new(grupos: grupos, sem_extracao: sem_extracao, **responsavel)
  end

  private

  def grupos
    fotos.group_by(&:montagem).map { |montagem, lista| Grupo.new(montagem: montagem, fotos: lista) }
  end

  def sem_extracao
    com_area = RecorteDaMontagem.prontos.select(:arquivo_id)
    @arquivos.ativos.where(category: "complemento", montagem_id: nil, extracao_estado: %w[sem_fotos falhou]).where.not(id: com_area).order(:id).to_a
  end

  def fotos
    extraidas = @arquivos.ativos.where(extracao_estado: "extraida").select(:id)
    @arquivos.ativos.where(category: "complemento", montagem_id: extraidas, foto_da_arte_id: nil)
             .includes(:montagem, :approved_version).order(:montagem_id, :id)
  end

  def responsavel
    return { responsavel: nil, minha: false, sem_responsavel: false } unless @quem

    { responsavel: @quem.rotulo(AREA), minha: @quem.minha?(AREA), sem_responsavel: !@quem.responsavel?(AREA) }
  end
end
