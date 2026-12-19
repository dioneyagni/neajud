# The gallery card's small picture (reestilização 2b): a 400 px WebP beside
# the preview, because a card shows ~250 px and the preview can be megabytes
# (a CMYK or UTIF one is never resized: p90 1.5 MB, the largest 223 MB). Made
# in the processing job, never in a request. It is only an optimization:
# without it (old versions, SVG previews, a failed convert) the card serves
# the preview itself.
#
# Usage: MiniaturaDaPrevia.gerar(version.preview_file) # => ".../preview/miniatura.webp" or nil
#        MiniaturaDaPrevia.existente(arquivo.preview_file) # => the path, or nil when there is none
class MiniaturaDaPrevia
  LADO = 400
  NOME = "miniatura.webp".freeze

  def self.caminho_de(preview_file)
    File.join(File.dirname(preview_file.to_s), NOME)
  end

  def self.existente(preview_file)
    return nil if preview_file.blank?

    caminho = caminho_de(preview_file)
    caminho if File.exist?(caminho)
  end

  # Only a PNG preview has one: the DXF's SVG is already a drawing, a few KB.
  def self.gerar(preview_file)
    return nil unless preview_file.to_s.end_with?(".png") && File.exist?(preview_file.to_s)

    caminho = caminho_de(preview_file)
    convertida = system("convert", "#{preview_file}[0]", "-thumbnail", "#{LADO}x#{LADO}>", "-quality", "80", caminho, err: File::NULL)
    return caminho if convertida && File.exist?(caminho)

    Rails.logger.error "[MiniaturaDaPrevia] convert failed for #{preview_file} (expected a PNG ImageMagick reads)"
    nil
  end
end
