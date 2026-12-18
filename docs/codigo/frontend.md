# Frontend gotchas

Read it before touching forms, dialogs, Turbo Streams or Stimulus. Moved out of `AGENTS.md` on 01/12/2026.

## Nested forms gotcha (<form> inside <dialog> breaks the parent form)

A `<form>` nested inside another `<form>` **automatically closes the outer form**
in the rendered DOM, even when the HTML source looks right. Submit buttons and
fields end up orphaned — clicking the button "does nothing".

```html
<!-- WRONG — <form> inside <dialog> inside <form> breaks the outer form -->
<form action="/movimentos">
  <div data-controller="client-select">
    <input name="client_id">
    <dialog>
      <form action="/clients">…</form>   <!-- ← closes the /movimentos form here -->
    </dialog>
  </div>
  <input type="submit">  <!-- ← ends up outside any form -->
</form>

<!-- RIGHT — dialog outside the main form, controller wraps both -->
<div data-controller="client-select">
  <form action="/movimentos">
    <input name="client_id">
  </form>
  <dialog>
    <!-- no <form> — uses fetch via Stimulus -->
    <div data-form-action="/clients">…</div>
  </dialog>
  <input type="submit">  <!-- ← inside the /movimentos form -->
</div>
```

**How to detect it:**
- RSpec request specs (`post /materiais, params: {...}`) **don't catch it** — they send HTTP directly, no DOM.
- `form.submit()` via JS also bypasses it.
- Only E2E with a real click (`page.click('input[type="submit"]')`) finds it.
- Check with `page.evaluate(() => document.querySelector('input[type="submit"]').form)` — if it's `null`, the form is broken.

## Turbo Stream gotcha (targets must always be in the DOM)

If an element is the target of `turbo_stream.replace` / `update` / `append`,
render its container (with the `id`) **unconditionally** and hide it with CSS
or an inner condition. Wrapping the container in `<% if %>` makes the stream
a silent no-op whenever the condition was false at page load: no error in the
log or the console, the UI just never updates.

```erb
<%# WRONG — #size-selection-section missing → update_molde's stream does nothing %>
<% if @arquivo.tamanho&.arquivo&.organize_error.present? %>
  <%= render "size_selection", arquivo: @arquivo %>
<% end %>

<%# RIGHT — always rendered; the partial hides itself until client + molde exist %>
<%= render "size_selection", arquivo: @arquivo %>
```

Regression history: `019535b` gated Size Selection like the WRONG example, so
picking a client + molde on an arte stopped showing the size (fixed in #75).
Test it with E2E: trigger the action, then assert the target became visible
*without* a reload.

## Stimulus gotchas (data-action event target)

When a method is called via `data-action="click->controller#method"`, `event.target` is the
element that was clicked (the button), NOT the element the controller lives on. Guard clauses
checking `e.target` against the controller element or a target element will **reject**
direct button clicks:

```javascript
// WRONG — Cancel button click sets e.target = button, not dialog
close(e) {
  if (e && e.target !== this.dialogTarget) return  // Cancel blocked!
  this.dialogTarget.close()
}

// RIGHT — separate backdrop handler from action handler
connect() {
  this.boundClose = this.backdropClose.bind(this)
}
open() {
  this.dialogTarget.showModal()
  this.dialogTarget.addEventListener("click", this.boundClose)
}
backdropClose(e) {
  if (e.target !== this.dialogTarget) return
  this.close()
}
close() {
  this.dialogTarget.close()
  this.dialogTarget.removeEventListener("click", this.boundClose)
}
```

## Tailwind 4 + daisyUI (base desde o PR 0 da reestilização, 17/12/2026)

- Entrada: `app/assets/tailwind/application.css`; saída (ignorada pelo git):
  `app/assets/builds/tailwind.css`, ligada no layout **antes** de `:app`.
  Sem o preflight do Tailwind e com tudo em camadas CSS: o CSS antigo (fora de
  camada) sempre vence, então telas não migradas não mudam.
- daisyUI 5 vem de `vendor/daisyui/*.mjs` (o binário avulso não resolve npm;
  sem Node). Atualizar: baixar de `github.com/saadeghi/daisyui/releases`.
- daisyUI com prefixo: `d-btn`, `d-navbar`… (o CSS antigo já usa `.btn`, `.alert`…); Tailwind sem prefixo (`flex`, `lg:hidden`). Tirar o `d-` quando a última tela migrar.
- Páginas antigas ficam com `data-theme="light"` fixo no `<html>`.
- Build: `bin/rails tailwindcss:build` (roda sozinho em `assets:precompile` e
  `db:test:prepare`, via `lib/tasks/tailwind_no_preparo.rake`). No dev, rode-o
  uma vez após clonar ou trocar de branch; `tailwindcss:watch` ao mexer em classes.
- Plano e decisões: `docs/reestilizacao.md`.
