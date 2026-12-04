# Etapa 2.13 (2/3): who answers for each área of pendências — a função and,
# optionally, one person of it. One row per área; nothing per pendência.
class CriaResponsaveisDePendencia < ActiveRecord::Migration[8.1]
  def change
    create_table :responsaveis_de_pendencia do |t|
      t.string :uuid, null: false
      t.string :area, null: false
      t.references :funcao, foreign_key: { to_table: :funcoes }
      t.references :user, foreign_key: true
      t.timestamps
    end
    add_index :responsaveis_de_pendencia, :uuid, unique: true
    add_index :responsaveis_de_pendencia, :area, unique: true
  end
end
