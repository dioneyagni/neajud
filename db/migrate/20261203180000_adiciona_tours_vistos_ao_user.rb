# Primeiros passos 6/6: which page tours the person has already seen (ids of
# the map's parts), so a tour opens by itself only on the first visit.
class AdicionaToursVistosAoUser < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :tours_vistos, :json, default: [], null: false
  end
end
