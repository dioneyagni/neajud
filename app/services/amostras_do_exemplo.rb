# The images of the sample data: every TIFF in config/exemplo/ (the format an arte takes) (the team drops
# more there; Primeiros passos 4/6a, decided 02/12/2026). `amostra(n, lado_mm)`
# hands back an upload-shaped copy of the n-th image (cycling through them)
# scaled to `lado_mm` at 300 dpi, so a DTF etiqueta has real sizes.
#
# Usage: AmostrasDoExemplo.new.amostra(0, 40) { |upload| ArquivoUploadService.call(upload, …) }
class AmostrasDoExemplo
  PASTA = Rails.root.join("config/exemplo")
  DPI = 300

  def initialize(pasta: PASTA, comando: ComandoExterno.new)
    @pasta = pasta
    @imagens = Dir[pasta.join("*.tif").to_s].sort
    @comando = comando
    raise ArgumentError, "no sample image in #{pasta}: expected at least one .tif" if @imagens.empty?
  end

  # Yields an ActionDispatch::Http::UploadedFile of the copy; the temp file
  # goes away after the block.
  def amostra(indice, lado_mm)
    origem = @imagens[indice % @imagens.size]
    px = (lado_mm / 25.4 * DPI).round
    Tempfile.create([ "amostra", ".tif" ]) do |copia|
      redimensionar(origem, px, copia.path)
      yield ActionDispatch::Http::UploadedFile.new(tempfile: copia, filename: File.basename(origem), type: "image/tiff")
    end
  end

  # Yields an upload of the sample corte (the .dxf in the folder), a copy the
  # block may consume. Usage: amostras.corte { |upload| ArquivoUploadService.call(upload, …) }
  def corte
    origem = Dir[@pasta.join("*.dxf").to_s].min || raise(ArgumentError, "no sample corte in #{@pasta}: expected a .dxf")
    Tempfile.create([ "corte", ".dxf" ]) do |copia|
      FileUtils.cp(origem, copia.path)
      yield ActionDispatch::Http::UploadedFile.new(tempfile: copia, filename: File.basename(origem), type: "image/vnd.dxf")
    end
  end

  private

  def redimensionar(origem, px, destino)
    resultado = @comando.rodar("convert", origem, "-resize", "#{px}x#{px}", "-units", "PixelsPerInch", "-density", DPI.to_s, "-compress", "lzw", destino)
    raise "could not scale #{origem} to #{px}px: #{resultado.saida}" unless resultado.ok
  end
end
