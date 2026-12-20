# The gallery's "Escala real" view (reestilização 2c): each arte's biggest
# piece drawn at its printed size, so pieces can be compared with each other.
# "Real" is relative between pieces (one zoom for all), not 1:1 with the
# screen. A piece the system can't measure (no DPI, an SVG preview) is not put
# on the scale: it would have a made-up size.
module EscalaRealHelper
  PecaEmEscala = Struct.new(:arquivo, :largura_cm, :miniatura, :parte, keyword_init: true)

  # The piece of the card's arte to draw: the largest by area among its active
  # files that have a measure and a PNG preview; nil when none has.
  # Usage: peca_em_escala(arquivo) # => #<struct arquivo=<Arquivo>, largura_cm=18.4, miniatura="/arquivos/…/preview?…">
  def peca_em_escala(arquivo)
    membros = arquivo.arte ? partes_da_arte(arquivo.arte).values.flatten : [ arquivo ]
    maior_peca_medida(membros)
  end

  # The arte page's "Escala real" tab: one piece per part (its largest measured
  # file), so the parts can be compared with each other; parts without a
  # measure are left out, as in the gallery.
  # Usage: pecas_da_arte_em_escala(arte) # => [#<struct parte="Cabedal", largura_cm=18.4, …>, …]
  def pecas_da_arte_em_escala(arte)
    partes_da_arte(arte).filter_map do |peca, membros|
      maior_peca_medida(membros, parte: peca&.nome)
    end
  end

  # Usage: rotulo_da_escala(peca) # => "TNS 19.tif · 18,4 cm"
  def rotulo_da_escala(peca)
    "#{peca.arquivo.filename}.#{peca.arquivo.extension} · #{number_with_precision(peca.largura_cm, precision: 1, separator: ',')} cm"
  end

  private

  def maior_peca_medida(membros, parte: nil)
    medidas = medidas_dos(membros)
    return nil if medidas.empty?

    peca, (largura, _altura) = medidas.max_by { |_, (larg, alt)| larg * alt }
    PecaEmEscala.new(arquivo: peca, largura_cm: (largura / 10).round(2), parte: parte,
                     miniatura: preview_arquivo_path(peca, t: peca.approved_version&.updated_at&.to_i, tamanho: "miniatura"))
  end

  def medidas_dos(membros)
    membros.filter_map do |membro|
      medidas = membro.approved_version&.medidas_mm
      [ membro, medidas ] if medidas && previa_png?(membro)
    end
  end

  def previa_png?(arquivo)
    caminho = arquivo.preview_file.to_s
    caminho.end_with?(".png") && File.exist?(caminho)
  end
end
