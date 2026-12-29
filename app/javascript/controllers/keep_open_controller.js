import { Controller } from "@hotwired/stimulus";

// Keeps a <details> the way the user left it when a page refresh morphs it.
export default class extends Controller {
  preserve(event) {
    if (event.detail.attributeName === "open") event.preventDefault();
  }
}
