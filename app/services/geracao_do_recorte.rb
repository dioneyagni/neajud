# Etapa 2.14 (montagem vetorial): renders one marked area of the montagem's PDF
# and saves it as a complemento photo pointing at the montagem (montagem_id), so
# it joins the /pendencias list like a photo extracted from the Corel file. The
# montagem becomes "extraida" at the first photo, which takes it off the list of
# montagens that do not extract. Runs in RecorteDaMontagemJob.
# Usage: GeracaoDoRecorte.call(recorte) # => recorte.estado == "pronta", recorte.foto set
class GeracaoDoRecorte
  def self.call(recorte, renderizador: RenderizadorDeRecorte.new)
    new(recorte, renderizador).call
  end

  def initialize(recorte, renderizador)
    @recorte = recorte
    @montagem = recorte.arquivo
    @renderizador = renderizador
  end

  def call
    raise "PDF of montagem #{@montagem.uuid} not ready; expected the PDF made before marking areas" unless @montagem.pdf_pronto?

    Dir.mktmpdir("recorte-") do |pasta|
      caminho = File.join(pasta, "recorte.tif")
      @renderizador.call(@montagem.pdf_path, { x: @recorte.x, y: @recorte.y, largura: @recorte.largura, altura: @recorte.altura }, caminho)
      guardar(caminho)
    end
    @recorte
  end

  private

  def guardar(caminho)
    numero = @montagem.recortes.where.not(foto_id: nil).count + 1
    File.open(caminho, "rb") do |tif|
      upload = ActionDispatch::Http::UploadedFile.new(tempfile: tif, filename: "#{@montagem.filename}-area-#{format('%02d', numero)}.tif", type: "image/tiff")
      foto = ArquivoUploadService.call(upload, remote_ip: nil, arquivo: Arquivo.new(client_id: @montagem.client_id, category: "complemento", montagem_id: @montagem.id))
      raise "area #{@recorte.uuid} of #{@montagem.uuid} not saved: #{foto.errors.full_messages.to_sentence}" unless foto.persisted?

      @recorte.update!(estado: "pronta", foto: foto)
    end
    @montagem.update!(extracao_estado: "extraida")
  end
end
