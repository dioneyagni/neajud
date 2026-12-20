import { Controller } from "@hotwired/stimulus"

// One zoom (pixels per cm) for every piece of the "Escala real" wall, kept in
// the browser so the next page and the next visit start where the person left.
export default class extends Controller {
  static targets = ["zoom", "parede"]

  connect() {
    const guardado = parseFloat(localStorage.getItem("escala-real-zoom"))
    if (guardado) this.zoomTarget.value = guardado
    this.aplicar()
  }

  aplicar() {
    const zoom = this.zoomTarget.value
    localStorage.setItem("escala-real-zoom", zoom)
    this.element.style.setProperty("--escala-z", zoom)
  }
}
