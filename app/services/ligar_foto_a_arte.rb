# Etapa 2.14 (3/3b, escolher arte existente): a photo of a montagem becomes the
# foto do tênis aprovado of an arte that already exists — nothing is created or
# approved, the arte keeps its state. A refusal leaves the photo pending.
#
# Usage: erros = LigarFotoAArte.call(foto, arquivo_da_arte) # => [] when linked
class LigarFotoAArte
  def self.call(foto, arquivo)
    erros = recusas(foto, arquivo)
    foto.update!(foto_da_arte_id: arquivo.arte_id) if erros.empty?
    erros
  end

  def self.recusas(foto, arquivo)
    erros = []
    erros << "#{foto.filename} is not a pending photo of a montagem" unless foto.complemento? && foto.montagem_id && foto.foto_da_arte_id.nil?
    erros << "Choose the arte." unless arquivo
    erros << "#{arquivo.filename} is not an arte" if arquivo && (arquivo.category != "artes" || arquivo.arte_id.nil?)
    erros
  end
  private_class_method :recusas
end
