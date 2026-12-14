# The project's interface to Ghostscript for one area of a montagem PDF
# (Etapa 2.14, montagem vetorial): renders only the rectangle, at 300 dpi (less
# when the area is so big the side would pass LADO_MAXIMO px), into a TIFF.
# Never call it inside a request (RecorteDaMontagemJob does).
# Usage: RenderizadorDeRecorte.new.call("/…/montagem.pdf", { x: 0.1, y: 0.2, largura: 0.3, altura: 0.2 }, "/…/foto.tif")
#        # => { largura_px: 1087, altura_px: 732 }
class RenderizadorDeRecorte
  Falha = Class.new(StandardError)
  DPI = 300
  LADO_MAXIMO = 12_000

  def call(pdf, area, saida)
    pagina_w, pagina_h = tamanho_da_pagina(pdf)
    w = area.fetch(:largura) * pagina_w
    h = area.fetch(:altura) * pagina_h
    dpi = [ DPI, (LADO_MAXIMO * 72.0 / [ w, h ].max).floor ].min
    desenhar(pdf, saida, w, h, area.fetch(:x) * pagina_w, pagina_h - (area.fetch(:y) + area.fetch(:altura)) * pagina_h, dpi)
    raise Falha, "area of #{pdf.inspect} not rendered; expected a TIFF at #{saida.inspect}" unless File.size?(saida)

    { largura_px: (w * dpi / 72.0).ceil, altura_px: (h * dpi / 72.0).ceil }
  end

  private

  # Points (1/72 in): the PDF was framed on the whole drawing, so the page is it.
  def tamanho_da_pagina(pdf)
    saida = IO.popen([ "identify", "-density", "72", "-format", "%w %h", "#{pdf}[0]" ], err: File::NULL, &:read)
    largura, altura = saida.split.map(&:to_f)
    raise Falha, "page size of #{pdf.inspect} unreadable (identify said #{saida.inspect}); expected \"W H\"" unless largura.to_f.positive? && altura.to_f.positive?

    [ largura, altura ]
  end

  def desenhar(pdf, saida, w, h, esquerda, baixo, dpi)
    FileUtils.mkdir_p(File.dirname(saida))
    feito = system("gs", "-q", "-dSAFER", "-dBATCH", "-dNOPAUSE", "-sDEVICE=tiff24nc", "-sCompression=lzw", "-r#{dpi}",
                   "-dTextAlphaBits=4", "-dGraphicsAlphaBits=4", "-dFirstPage=1", "-dLastPage=1",
                   "-dDEVICEWIDTHPOINTS=#{w}", "-dDEVICEHEIGHTPOINTS=#{h}", "-dFIXEDMEDIA",
                   "-sOutputFile=#{saida}", "-c", "<</Install {#{-esquerda} #{-baixo} translate}>> setpagedevice", "-f", pdf.to_s, err: File::NULL)
    raise Falha, "gs exited #{$?.exitstatus} rendering #{pdf.inspect}; expected a readable PDF" unless feito
  end
end
