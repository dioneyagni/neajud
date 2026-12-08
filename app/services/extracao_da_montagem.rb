# Etapa 2.14 (2/3): separates a montagem's photos, each into its own
# complemento Arquivo pointing at it (montagem_id). Runs in
# ExtracaoDaMontagemJob. Idempotent: a montagem already extracted is left alone.
# Usage: ExtracaoDaMontagem.call(arquivo) # => arquivo.extracao_estado == "extraida"
class ExtracaoDaMontagem
  def self.call(arquivo, extrator: ExtratorDeMontagem.new)
    new(arquivo, extrator).call
  end

  def initialize(arquivo, extrator)
    @arquivo = arquivo
    @extrator = extrator
  end

  def call
    return @arquivo if @arquivo.extracao_estado == "extraida"

    Dir.mktmpdir("montagem-") do |pasta|
      fotos = @extrator.call(@arquivo.approved_version.original_path, pasta)
      fotos.each_with_index { |foto, i| guardar(foto[:arquivo], i + 1) }
      @arquivo.update!(extracao_estado: fotos.empty? ? "sem_fotos" : "extraida")
    end
    @arquivo
  end

  private

  def guardar(caminho, numero)
    File.open(caminho, "rb") do |tif|
      upload = ActionDispatch::Http::UploadedFile.new(tempfile: tif, filename: "#{@arquivo.filename}-foto-#{format('%02d', numero)}.tif", type: "image/tiff")
      foto = ArquivoUploadService.call(upload, remote_ip: nil, arquivo: Arquivo.new(client_id: @arquivo.client_id, category: "complemento", montagem_id: @arquivo.id))
      raise "photo #{numero} of #{@arquivo.uuid} not saved: #{foto.errors.full_messages.to_sentence}" unless foto.persisted?
    end
  end
end
