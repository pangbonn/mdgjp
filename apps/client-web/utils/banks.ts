export interface ThaiBank {
  code: string
  name: string
  color: string
  textColor: string
}

export const THAI_BANKS: ThaiBank[] = [
  { code: 'KBANK', name: 'กสิกรไทย',       color: '#138f2d', textColor: '#fff' },
  { code: 'SCB',   name: 'ไทยพาณิชย์',     color: '#4e2e7f', textColor: '#fff' },
  { code: 'KTB',   name: 'กรุงไทย',         color: '#1ba5e1', textColor: '#fff' },
  { code: 'BBL',   name: 'กรุงเทพ',         color: '#1e4598', textColor: '#fff' },
  { code: 'BAY',   name: 'กรุงศรี',         color: '#fec43b', textColor: '#1a1a1a' },
  { code: 'TTB',   name: 'ทหารไทยธนชาต',   color: '#2f81c5', textColor: '#fff' },
  { code: 'GSB',   name: 'ออมสิน',          color: '#eb198d', textColor: '#fff' },
  { code: 'BAAC',  name: 'เพื่อการเกษตร',  color: '#4b9b1d', textColor: '#fff' },
  { code: 'UOB',   name: 'ยูโอบี',          color: '#0b3979', textColor: '#fff' },
  { code: 'CIMB',  name: 'ซีไอเอ็มบี',     color: '#c1272d', textColor: '#fff' },
] as const

export function getBankByCode(code: string): ThaiBank | undefined {
  return THAI_BANKS.find(b => b.code === code)
}
