# Etapa 2.14 (3/3b): the photo of a montagem, once resolved, stands as the
# "foto do tênis aprovado" of the arte it became; a photo with no arte is pending.
class AdicionaFotoDaArteAoArquivo < ActiveRecord::Migration[8.1]
  def change
    add_column :arquivos, :foto_da_arte_id, :integer
    add_index :arquivos, :foto_da_arte_id
  end
end
