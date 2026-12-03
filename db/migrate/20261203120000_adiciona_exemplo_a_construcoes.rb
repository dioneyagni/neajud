# Primeiros passos 4/6d: the sample dublagem has its own construção, so it
# carries the `exemplo` mark too (ExemploDaEmpresa erases it with the rest).
class AdicionaExemploAConstrucoes < ActiveRecord::Migration[8.1]
  def change
    add_column :construcoes, :exemplo, :boolean, default: false, null: false
    add_index :construcoes, :exemplo
  end
end
