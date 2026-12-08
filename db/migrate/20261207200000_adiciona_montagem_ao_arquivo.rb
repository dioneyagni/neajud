# Etapa 2.14 (2/3): a foto extraída de uma montagem (.cdr/.ai) é um Arquivo
# complemento que aponta para a montagem; a montagem guarda o resultado da
# extração (extraida, sem_fotos, falhou).
class AdicionaMontagemAoArquivo < ActiveRecord::Migration[8.1]
  def change
    add_reference :arquivos, :montagem, foreign_key: { to_table: :arquivos }, null: true
    add_column :arquivos, :extracao_estado, :string
  end
end
