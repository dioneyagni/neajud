# O tailwindcss-rails só liga o build a test:prepare/spec:prepare; aqui o banco
# de teste (bin/e2e, CI e bin/rspec) é preparado por db:test:prepare. Sem este
# gancho o layout falha em teste por falta de builds/tailwind.css.
Rake::Task["db:test:prepare"].enhance([ "tailwindcss:build" ]) if Rake::Task.task_defined?("db:test:prepare")
