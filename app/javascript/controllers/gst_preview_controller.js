
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "amount",
    "gstRate",
    "gstType",
    "taxable",
    "cgst",
    "sgst",
    "igst",
    "totalTax",
    "total"
  ]

  connect() {
    this.calculate()
  }

  calculate() {
    const amount = Number(this.amountTarget.value) || 0
    const rate = Number(this.gstRateTarget.value) || 0
    const gstType = this.gstTypeTarget.value

    let taxable = amount
    let tax = 0

    if (gstType !== "none" && amount > 0 && rate > 0) {
      taxable = Math.round((amount / (1 + rate / 100) + Number.EPSILON) * 100) / 100
      tax = Math.round((amount - taxable + Number.EPSILON) * 100) / 100
    }

    let cgst = 0
    let sgst = 0
    let igst = 0

    if (gstType === "intra_state") {
      cgst = Math.round((tax / 2 + Number.EPSILON) * 100) / 100
      sgst = Math.round((tax - cgst + Number.EPSILON) * 100) / 100
    } else if (gstType === "inter_state") {
      igst = tax
    }

    this.taxableTarget.textContent = this.format(taxable)
    this.cgstTarget.textContent = this.format(cgst)
    this.sgstTarget.textContent = this.format(sgst)
    this.igstTarget.textContent = this.format(igst)
    this.totalTaxTarget.textContent = this.format(tax)
    this.totalTarget.textContent = this.format(amount)
  }

  format(value) {
    return new Intl.NumberFormat("en-IN", {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2
    }).format(value)
  }
}
