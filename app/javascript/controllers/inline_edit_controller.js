import { Controller } from "@hotwired/stimulus";

// Swaps a read-only value for its form in place, and back on cancel.
export default class extends Controller {
  static targets = ["display", "form"];

  edit() {
    this.#toggle(true);
    this.formTarget.querySelector("input:not([type=hidden])")?.focus();
  }

  cancel() {
    this.formTarget.querySelector("form")?.reset();
    this.#toggle(false);
  }

  #toggle(editing) {
    for (const element of this.displayTargets) element.hidden = editing;
    this.formTarget.hidden = !editing;
  }
}
