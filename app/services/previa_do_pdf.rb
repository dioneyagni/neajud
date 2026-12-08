# Etapa 2.14 (conversão): the preview image of a PDF's first page, for the
# gallery card and the arquivo page (ImageMagick + Ghostscript, both already
# system packages). The page is the whole drawing: the PDF was framed on it.
# Usage: PreviaDoPdf.call("/…/montagem.pdf", "/…/preview/preview.png")
class PreviaDoPdf
  Falha = Class.new(StandardError)

  def self.call(pdf, saida)
    FileUtils.mkdir_p(File.dirname(saida))
    feito = system("convert", "-density", "100", "-background", "white", "#{pdf}[0]", "-flatten",
                   "-resize", "1200x1200>", "-define", "png:color-type=2", saida.to_s, err: File::NULL)
    raise Falha, "preview of #{pdf.inspect} not made (convert exited #{$?.exitstatus}); expected a readable PDF" unless feito && File.exist?(saida)

    saida
  end
end
