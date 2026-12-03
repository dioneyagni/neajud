import { Controller } from "@hotwired/stimulus"

// Primeiros passos 6/6: the page's first-visit tour. The steps come from the
// map (config/mapa.yml) as JSON; "Sair" and "Terminar" tell the server the
// person saw it (POST /tours), so it stops opening by itself.
export default class extends Controller {
  static targets = ["texto", "contador", "proximo", "sair"]
  static values = { passos: Array, parte: String, url: String, abrir: Boolean }

  connect() {
    this.indice = 0
    if (this.abrirValue && this.passosValue.length) this.mostrar()
  }

  disconnect() { this.destacar(null) }

  mostrar() {
    const passo = this.passosValue[this.indice]
    this.element.hidden = false
    this.textoTarget.textContent = passo.texto
    this.contadorTarget.textContent = `Passo ${this.indice + 1} de ${this.passosValue.length}`
    this.proximoTarget.textContent = this.indice === this.passosValue.length - 1 ? "Terminar" : "Próximo"
    this.destacar(passo.alvo)
  }

  proximo() {
    if (this.indice >= this.passosValue.length - 1) return this.fechar()
    this.indice += 1
    this.mostrar()
  }

  fechar() {
    this.element.hidden = true
    this.destacar(null)
    const csrf = document.querySelector('meta[name="csrf-token"]')?.content
    const dados = new FormData()
    dados.append("parte", this.parteValue)
    fetch(this.urlValue, { method: "POST", body: dados, headers: csrf ? { "X-CSRF-Token": csrf } : {} })
  }

  // Marks the element the step talks about; a missing selector is just no highlight.
  destacar(seletor) {
    document.querySelectorAll(".tour-alvo").forEach((el) => el.classList.remove("tour-alvo"))
    const alvo = seletor && document.querySelector(seletor)
    if (!alvo) return
    alvo.classList.add("tour-alvo")
    alvo.scrollIntoView({ block: "center", behavior: "smooth" })
  }
}
