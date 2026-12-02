# The E2E's sample data (Primeiros passos 3/6): a client marked `exemplo`, as
# the 4/6 stage will create them — there is no screen that makes one.
# Usage: bin/rails runner -e test e2e/support/marcar_exemplo.rb "<nome>"
nome = ARGV.fetch(0)
Client.create!(name: nome, responsible: "Responsável do exemplo", exemplo: true)
puts "ok"
