# The single source of the app version is the VERSION file at the repo root;
# release-please bumps it in the release PR (etapa 3.5). Read once at boot.
module Neajud
  # Neajud.versao # => "0.1.0"
  def self.versao
    @versao ||= Rails.root.join("VERSION").read.strip
  end
end
