# Etapa 2.14 (3/3b): resolves a photo of a montagem. The designer says which
# molde, número (referência) and nome it is and sends the production file; the
# arte is born with that file and already approved ("sem esperar aprovação",
# decided 07/12/2026), and the photo stays on it as the foto do tênis aprovado.
# Everything is checked before anything is saved; a refusal leaves the photo
# pending, with `errors` saying why.
#
# Usage: resolucao = ResolverFoto.call(foto, molde: molde, numero: "20", nome: "Bluey Azul",
#                                      upload: params[:original_file], user: Current.user, remote_ip: request.remote_ip)
#        resolucao.ok? # => true; resolucao.arquivo.arte.titulo # => "001-TNS · 20 · Bluey Azul"
class ResolverFoto
  Resolucao = Struct.new(:arquivo, :errors, keyword_init: true) do
    def ok? = errors.empty?
  end

  CANAL = "outro".freeze
  DETALHE = "Foto da montagem".freeze

  def self.call(foto, molde:, numero:, nome:, upload:, user:, remote_ip:)
    new(foto, molde, numero.to_s.squish, nome.to_s.squish, upload, user, remote_ip).call
  end

  def initialize(foto, molde, numero, nome, upload, user, remote_ip)
    @foto = foto
    @molde = molde
    @numero = numero
    @nome = nome
    @upload = upload
    @user = user
    @remote_ip = remote_ip
  end

  def call
    erros = recusas
    return Resolucao.new(errors: erros) if erros.any?

    arquivo = ArquivoUploadService.call(@upload, remote_ip: @remote_ip, arquivo: novo_arquivo)
    return Resolucao.new(arquivo: arquivo, errors: arquivo.errors.full_messages) unless arquivo.persisted?

    aprovar_e_ligar!(arquivo)
    Resolucao.new(arquivo: arquivo, errors: [])
  end

  private

  def recusas
    erros = []
    erros << "#{@foto.filename} is not a pending photo of a montagem" unless @foto.complemento? && @foto.montagem_id && @foto.foto_da_arte_id.nil?
    erros << "Choose the molde." unless @molde
    erros << "Fill in the número." if @numero.blank?
    erros << "Fill in the nome." if @nome.blank?
    erros << "Choose the production file." unless @upload.respond_to?(:original_filename)
    erros << repetida if erros.empty? && repetida
    erros
  end

  # Same molde + referência + nome is the same arte (the upload's rule): not made twice.
  def repetida
    return @repetida if defined?(@repetida)

    existente = Arquivo.ativos.where(category: "artes", molde: @molde).includes(:referencia)
                       .find { |a| a.referencia && TextoComparavel.iguais?(a.referencia.nome, @numero) && TextoComparavel.iguais?(a.nome, @nome) }
    @repetida = existente && "The arte #{existente.arte.titulo} already exists; send the file to it from its page."
  end

  def novo_arquivo
    referencia = Referencia.do_molde!(@molde, @numero)
    Arquivo.new(molde: @molde, referencia: referencia, nome: @nome, client: @molde.client, modelo: @molde.modelo)
  end

  def aprovar_e_ligar!(arquivo)
    Arquivo.transaction do
      AprovacaoArte.create!(arquivo: arquivo, arquivo_version: arquivo.approved_version, user: @user, canal: CANAL,
                            canal_detalhe: DETALHE, aprovado_em: Date.current)
      @foto.update!(foto_da_arte_id: arquivo.arte_id)
    end
  end
end
