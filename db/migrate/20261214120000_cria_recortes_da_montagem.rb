# Etapa 2.14 (montagem vetorial): each area a person marked over a montagem's
# PDF. The rectangle is a proportion of the PDF page (0..1, from the top-left),
# never screen pixels; the job renders it at 300 dpi into a complemento photo.
class CriaRecortesDaMontagem < ActiveRecord::Migration[8.1]
  def change
    create_table :recortes_da_montagem do |t|
      t.string :uuid, null: false
      t.references :arquivo, null: false, foreign_key: true
      t.float :x, null: false
      t.float :y, null: false
      t.float :largura, null: false
      t.float :altura, null: false
      t.string :estado, null: false, default: "gerando"
      t.datetime :pedido_em
      t.references :foto, foreign_key: { to_table: :arquivos }
      t.timestamps
    end
    add_index :recortes_da_montagem, :uuid, unique: true
  end
end
