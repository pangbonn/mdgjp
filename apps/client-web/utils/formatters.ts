const THAI_MONTHS_SHORT = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.']
const THAI_MONTHS_FULL  = ['มกราคม','กุมภาพันธ์','มีนาคม','เมษายน','พฤษภาคม','มิถุนายน','กรกฎาคม','สิงหาคม','กันยายน','ตุลาคม','พฤศจิกายน','ธันวาคม']

export function formatCurrency(amount: number): string {
  return '฿' + amount.toLocaleString('th-TH')
}

export function formatDate(iso: string): string {
  if (!iso) return ''
  const d = new Date(iso)
  const day = d.getDate()
  const month = THAI_MONTHS_FULL[d.getMonth()]
  const year = d.getFullYear() + 543  // พ.ศ.
  return `${day} ${month} ${year}`
}

export function formatDateShort(iso: string): string {
  if (!iso) return ''
  const d = new Date(iso)
  const day = d.getDate()
  const month = THAI_MONTHS_SHORT[d.getMonth()]
  const year = d.getFullYear() + 543
  return `${day} ${month} ${year}`
}

export function formatCountdown(seconds: number): string {
  if (seconds <= 0) return '00:00'
  const h = Math.floor(seconds / 3600)
  const m = Math.floor((seconds % 3600) / 60)
  const s = seconds % 60
  if (h > 0) return `${String(h).padStart(2,'0')}:${String(m).padStart(2,'0')}:${String(s).padStart(2,'0')}`
  return `${String(m).padStart(2,'0')}:${String(s).padStart(2,'0')}`
}

export function formatDepositAmount(total: number, percent: number): number {
  return Math.ceil(total * percent / 100)
}
