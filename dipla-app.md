# Marda Tour — Flutter App: UX/UI Psychology Design

> อ้างอิง: client-web components + หลักจิตวิทยาการออกแบบ
> อัปเดต: 2026-03-10

---

## หลักจิตวิทยา UX ที่ใช้ทั้ง App

| หลักการ | ใช้ที่ไหน |
|---------|---------|
| **Social Proof** | ดาว ★ + จำนวนรีวิว + "จอง 2,400+ คนแล้ว" บน TourCard ทุกใบ |
| **Scarcity** | "เหลือ 3 ที่นั่ง!" badge สีแดงกระพริบ |
| **Urgency** | นับถอยหลัง Early Bird countdown |
| **Loss Aversion** | "อย่าพลาด! ราคานี้หมดใน 18:15:30" |
| **Authority** | โลโก้ partner + "ไกด์ผ่านการรับรอง" + จำนวน trip สำเร็จ |
| **Reciprocity** | เห็นรูปสวย + ข้อมูลครบก่อนให้จ่าย |
| **Anchoring** | แสดงราคาเต็ม ขีดทิ้ง → ราคา Early Bird |
| **Endowment Effect** | "การจองของคุณ", "ทริปของคุณ" ใช้คำว่า "ของคุณ" |
| **Cognitive Load ↓** | Booking 1 task/step, progress bar ชัดเจน |
| **Fitts's Law** | ปุ่ม CTA ≥ 52dp สูง, เต็มความกว้างบน mobile |
| **Hick's Law** | BottomNav 4 แท็บ (ไม่เกิน 5), Filter มี preset |
| **Peak-End Rule** | หน้า "จองสำเร็จ" มี animation confetti + ข้อความอบอุ่น |
| **Progressive Disclosure** | Tour Detail → แสดง tab ทีละอัน |
| **F-Pattern** | ชื่อทัวร์ บนซ้าย / ราคา ล่างซ้าย / CTA ล่างขวา |
| **Color Psychology** | Green = ธรรมชาติ/ปลอดภัย, Amber = ความอบอุ่น/ดาว, Red = ด่วน/เหลือน้อย |
| **Gestalt (Proximity)** | ราคา + ปุ่มจอง อยู่ใน row เดียวกัน |
| **Familiarity** | Pattern ตรงกับ web ทุกจุด — ผู้ใช้ใช้ web → เปิด app ไม่งง |

---

## 1. Splash Screen + Onboarding

```
┌─────────────────────────────────┐
│                                 │
│         [ภาพป่าพร้อม mist]      │ ← FullScreen image
│                                 │
│         🌿 Marda Tour           │ ← Center, font w800, สี white
│    ท่องเที่ยวป่าแบบมืออาชีพ      │ ← caption, white/80
│                                 │
│  ●  ○  ○  (3 onboarding pages)  │
└─────────────────────────────────┘
```

**3 Onboarding Slides (แสดงครั้งแรก, ข้ามได้):**

| Slide | ภาพ | หัวข้อ | คำอธิบาย | จิตวิทยา |
|-------|-----|--------|---------|---------|
| 1 | ภาพไกด์นำทาง | "ปลอดภัย 100%" | ไกด์ผ่านการรับรอง + ประกันทุกทริป | Authority |
| 2 | ภาพกลุ่มนักเดินทาง | "จอง 2,400+ ทริปแล้ว" | คนเยอะเชื่อถือได้ | Social Proof |
| 3 | ภาพวิวสวยงาม | "จองง่าย ใน 3 นาที" | ไม่ยุ่งยาก | Cognitive Load ↓ |

**Bottom:** `[เริ่มต้นใช้งาน]` ElevatedButton สีเขียว เต็มความกว้าง

---

## 2. Home Screen

### AppBar — Frosted Glass (scroll-aware)
```dart
// bg เปลี่ยนตาม scroll position
// scroll = 0      → white/20 + blur(10)   [frosted glass บน hero]
// scroll > heroH  → forest #1A3C2E solid  [transition 200ms]

SliverAppBar(
  title: Row(children: [Logo(h:32), SizedBox(8), Text('Marda Tour')]),
  actions: [LanguageSwitcher(), NotificationBell()],
  backgroundColor: Colors.transparent, // จัดการผ่าน scroll listener
  elevation: 0,
  pinned: true,
)

// Spec
// logo size     : 32×32dp
// text+icon     : Colors.white (ตลอด)
// bg บน hero    : white/20 + blur(10) → ClipRect + BackdropFilter
// bg หลัง scroll: forest #1A3C2E solid → AnimatedContainer 200ms
// elevation     : 0 (ไม่มีเงา)
```

```
ตอนอยู่บนสุด (scroll = 0)
┌──────────────────────────────────┐
│░░ white/20 blur ░░░░░░░░░░░░░░░░│  โปร่งนิดนึง เห็นภาพทะลุ
│ [🌿 M] Marda Tour      🔔  🌐  │
│░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░│

เมื่อ scroll ลง (ผ่าน hero แล้ว)
┌──────────────────────────────────┐
│▓▓ forest #1A3C2E ▓▓▓▓▓▓▓▓▓▓▓▓▓│  เปลี่ยนเป็น solid forest
│ [🌿 M] Marda Tour      🔔  🌐  │  logo+text ยังขาวเหมือนเดิม
│▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│
```

> **จิตวิทยา:** Frosted Glass บน hero → immersive, โลโก้อ่านออกชัดทุกพื้นหลัง
> Solid forest หลัง scroll → contrast ดี ไม่ขัดกับ card สีขาวด้านล่าง

---

### Section 1: Hero Banner
```
┌─────────────────────────────────┐
│ [ภาพป่า full-bleed h:280]       │
│ ██████gradient████████████████  │
│                                 │
│  🔴● กำลังฮิต: ดอยหลวงเชียงดาว  │ ← hot badge กระพริบ (Urgency)
│                                 │
│  สัมผัสความงาม                  │
│  ป่าไทย ✨                       │ ← text-leaf สี leaf
│  ในมุมที่ไม่เคยเห็น              │
│                                 │
│  [🔍 ค้นหาทัวร์... ]  [ค้นหา]   │ ← SearchBar บน gradient
└─────────────────────────────────┘
```

- PageView auto-play 5s + dot indicator (3-5 สไลด์)
- Gradient overlay `forest→transparent` ด้านล่าง
- SearchBar ลอยทับด้านล่างของ hero

---

### Section 2: Trust Bar
```
╔════════╤════════╤════════╤════════╗
║ 👥     │ ✅     │ 🎯     │ 🛡️     ║
║ 2,400+ │ ผ่าน   │ 98%    │ ประกัน ║
║ ทริป   │การรับรอง│ success│ทุกทริป ║
╚════════╧════════╧════════╧════════╝
```

- bg: `forest` (เขียวเข้ม) ตามเว็บ
- icon สี `leaf`, ตัวเลขสีขาว bold
- ขนาด: h:88 ไม่มี scroll

> **จิตวิทยา:** Authority + Social Proof ทันทีหลัง hero

---

### Section 3: ทัวร์ยอดนิยม

```dart
Column(children: [
  SectionHeader(title:'ทัวร์ยอดนิยม', action:'ดูทั้งหมด →'),
  SizedBox(h:16),
  SizedBox(
    height: 280,
    child: ListView.builder(
      scrollDirection: Axis.horizontal,
      itemBuilder: (_,i) => TourCardH(tour: tours[i]),
    ),
  ),
])
```

**TourCard (Horizontal Scroll)**
```
┌──────────────────┐
│ [ภาพ h:160]      │  ← CachedNetworkImage
│ [🔥 ยอดนิยม]     │  ← badge top-left, bg:primary
├──────────────────┤
│ ดอยอินทนนท์      │  ← font bold, สี forest
│ ⭐4.9  (124)     │  ← amber stars
│ 📍 เชียงใหม่     │
│ เริ่ม ฿2,900/คน  │  ← สี primary, font w800
└──────────────────┘
width: 200, radius: 16
```

> **จิตวิทยา:** Horizontal scroll → curiosity gap ให้เลื่อนดูต่อ

---

### Section 4: หมวดหมู่
```
┌────────┬────────┬────────┐
│  🥾    │  🤿    │  ⛺    │
│เดินป่า │ ดำน้ำ  │แคมปิ้ง │
├────────┼────────┼────────┤
│  🏔️   │  🌊    │  🌿    │
│ผจญภัย │ ทะเล   │ธรรมชาติ│
└────────┴────────┴────────┘
GridView 2×3, aspectRatio: 1.2
```

- bg: `mist` rounded-2xl border slate-100
- icon ใหญ่ 32px + label ตัวเล็ก
- active: border-primary bg-primary/10

---

### Section 5: ที่นั่งใกล้เต็ม (Urgency)

```
╔══════════════════════════════════╗
║ 🔴 ที่นั่งใกล้เต็ม!              ║  ← icon กระพริบ (AnimatedBuilder)
║ จองก่อนที่นั่งหมด               ║
╠══════════════════════════════════╣
║ [รูป w:100]  ดอยผาแดง           ║
║              ⚡ เหลือ 3 ที่!    ║  ← สีแดง, font bold
║              📍 น่าน · 2 วัน    ║
║              ฿1,900  [จองด่วน]  ║  ← button แดง
╠══════════════════════════════════╣
║ [รูป w:100]  ภูกระดึง 4 วัน     ║
║              ⚡ เหลือ 5 ที่!    ║
╚══════════════════════════════════╝
```

> **จิตวิทยา:** Scarcity + Urgency + Loss Aversion รวมกัน — conversion สูงสุด

---

### Section 6: Early Bird Countdown

```
╔══════════════════════════════════╗
║                                  ║
║  bg: earth (#5C4033) rounded-3xl  ║
║                                  ║
║  🔥 EARLY BIRD                   ║
║  จองก่อน                         ║
║  ราคาพิเศษ!                      ║
║                                  ║
║  ⏰ หมดใน                        ║
║  [ 18 ] : [ 15 ] : [ 30 ]        ║  ← แต่ละกล่อง Container bg:white/20
║   ชม.      นาที    วินาที         ║
║                                  ║
║  [ดูโปรโมชัน →]                  ║
╚══════════════════════════════════╝
```

- Countdown อัปเดตทุก 1 วินาที (Timer.periodic)
- ตัวเลข flip animation (AnimatedSwitcher)

> **จิตวิทยา:** Urgency + Loss Aversion + Anchoring

---

### Section 7: รีวิวจากลูกค้า

```
SectionHeader('รีวิวจากลูกค้า ❤️')

[ReviewCard]  [ReviewCard]  → horizontal scroll

ReviewCard:
┌────────────────────┐
│ [avatar 44]  ชื่อ   │
│              ⭐⭐⭐⭐⭐│
│ ทริป: ดอยอินทนนท์  │  ← italic, สี slate-400
├────────────────────┤
│ "ประทับใจมากๆ      │
│  ไกด์ดูแลดี..."    │
├────────────────────┤
│ [รูป] [รูป] [รูป]  │  ← photo_urls max 3
└────────────────────┘
width: 300, radius: 24 (ตาม web rounded-3xl)
```

> **จิตวิทยา:** Social Proof ที่แข็งแกร่งที่สุด = รีวิวจริง + รูปจริง

---

### Section 8: ทำไมต้อง Marda?

```
bg: forest, text: white

"ทำไมต้องเลือก Marda?
ทัวร์ป่าที่ดีที่สุด"  ← leaf highlight

🌳  ไกด์มืออาชีพ
    ไกด์ผ่านการอบรม + First Aid ทุกคน

🏥  ความปลอดภัยสูงสุด
    ประกันกลุ่มทุกทริป เครื่องมือฉุกเฉินครบ

🌱  ท่องเที่ยวอย่างยั่งยืน
    Leave No Trace · รักษาสิ่งแวดล้อม

★★★★★ 4.9/5  (floating card สีขาว)
```

---

### Section 9: Partners

```
"พาร์ทเนอร์ที่ไว้วางใจ"
[โลโก้] [โลโก้] [โลโก้]  → horizontal scroll, grayscale → color onHover
```

---

## 3. Search Screen

> เปิดเมื่อกด SearchBar จากหน้าใดก็ได้ — autofocus keyboard ขึ้นทันที

### AppBar
```
┌────────────────────────────────────┐
│ ←  [🔍 ค้นหาทัวร์...        ] [✕] │  ← autofocus, keyboard ขึ้นทันที
└────────────────────────────────────┘
```

### State 1 — ยังไม่พิมพ์อะไร
```
┌────────────────────────────────────┐
│  ค้นหาล่าสุด                  ลบ  │
│  🕐 ดอยอินทนนท์                   │  🧠 Reduce Friction — ไม่ต้องพิมพ์ซ้ำ
│  🕐 ทัวร์เชียงใหม่ 3 วัน           │
│  🕐 ภูกระดึง                       │
├────────────────────────────────────┤
│  ยอดนิยม                           │
│  🔥 ดอยหลวงเชียงดาว               │  🧠 Social Proof — คนอื่น search อะไร
│  🔥 เขาใหญ่แคมปิ้ง                │
│  🔥 ทะเลสาบเชียงราย               │
├────────────────────────────────────┤
│  เลือกตามอารมณ์ 🎯                 │
│  ┌────────┐ ┌────────┐ ┌────────┐ │  🧠 Hick's Law — ไม่รู้จะหาอะไร
│  │  🥾    │ │  ⛺    │ │  🌊    │ │       ให้เลือกจาก mood แทน
│  │ เดินป่า│ │แคมปิ้ง │ │ ทะเล   │ │
│  └────────┘ └────────┘ └────────┘ │
└────────────────────────────────────┘
```

### State 2 — กำลังพิมพ์ (Autocomplete)
```
┌────────────────────────────────────┐
│ ←  [🔍 ดอย                  ] [✕] │
├────────────────────────────────────┤
│  📍 ดอยอินทนนท์ · เชียงใหม่       │  🧠 Fuzzy search — พิมพ์ผิดนิดก็เจอ
│  📍 ดอยหลวงเชียงดาว · เชียงใหม่   │       match ชื่อทัวร์ + สถานที่
│  📍 ดอยผาแดง · น่าน               │
│  ─────────────────────────────     │
│  🔍 ค้นหา "ดอย" ทั้งหมด  →        │  ← fallback ถ้าไม่เห็นที่ต้องการ
└────────────────────────────────────┘
```

### State 3 — ไม่พบผลลัพธ์ (ห้ามปล่อยตัน!)
```
┌────────────────────────────────────┐
│ ←  [🔍 ภูเขาไฟ              ] [✕] │
├────────────────────────────────────┤
│                                    │
│            🗺️                     │
│     ไม่พบ "ภูเขาไฟ"               │
│     ลองค้นหาอื่นดูไหม?             │
│                                    │
│  บางทีหมายถึง...                   │  🧠 Error Recovery — อย่าปล่อยตัน
│  → ภูกระดึง                       │       แนะนำทางออกเสมอ
│  → ภูชี้ฟ้า                        │
│  → ภูเรือ                          │
│                                    │
│  [ดูทัวร์ยอดนิยมแทน]              │
└────────────────────────────────────┘
```

---

## 4. Tour List Screen

### AppBar + Search Bar
```
┌────────────────────────────────────┐
│ ←  ทัวร์ทั้งหมด                   │
│ ┌──────────────────────────────┐   │
│ │ 🔍 ค้นหาทัวร์...              │   │  กด → เปิด Search Screen
│ └──────────────────────────────┘   │
└────────────────────────────────────┘
```

### Quick Filter Bar (Sticky)
```
┌────────────────────────────────────┐
│ [ทั้งหมด✓] [เชียงใหม่] [ภาคเหนือ] │  → horizontal scroll
│ [ทะเล] [แคมปิ้ง] [1-2วัน]         │
└────────────────────────────────────┘
```
- Selected: `bg:primary text:white`
- มี filter active: แสดง `⚙️ 2` badge บอกจำนวน

### Result Bar + Sort
```
┌────────────────────────────────────┐
│  พบ 24 ทัวร์    [⚙️ กรอง (2)] [↕️]│  🧠 Feedback — รู้ว่ากรองอยู่กี่ตัว
└────────────────────────────────────┘
```

**Sort Bottom Sheet (กด ↕️)**
```
┌────────────────────────────────────┐
│  ─── เรียงตาม ───                  │
│  ● แนะนำ (default)                 │
│  ○ ราคา: น้อย → มาก               │
│  ○ ราคา: มาก → น้อย               │
│  ○ คะแนนรีวิว สูงสุด              │
│  ○ ออกเดินทางเร็วที่สุด            │
└────────────────────────────────────┘
```

### TourCard (Vertical List)
```
┌────────────────────────────────────┐
│ [ภาพ h:200 full-width]             │
│  [🔥 ยอดนิยม]    [⚡ เหลือ 3 ที่!] │  badges overlay top
├────────────────────────────────────┤
│ ดอยอินทนนท์ 3 วัน 2 คืน           │  h3 bold forest    ← F-Pattern
│ ⭐ 4.9  (124 รีวิว)  👥 248 คน     │  amber + slate
│ 📍 เชียงใหม่  🗓️ ออกทริปทุกวันศุกร์│
│ ────────────────────────────────── │
│ เริ่มต้น                           │
│ ~~฿4,500~~  ฿2,900/คน  [จองเลย →] │  🧠 Anchoring: ราคาเต็ม → Early Bird
└────────────────────────────────────┘
radius: 16, margin-bottom: 16
```

> **จิตวิทยา:** F-pattern — ชื่อ (บนซ้าย), สถิติ (กลาง), ราคา+CTA (ล่าง Gestalt proximity)

### Filter Bottom Sheet (กด ⚙️)
```
┌────────────────────────────────────┐
│  ─── drag handle ───               │
│  ตัวกรอง (2 ที่เลือก)    [รีเซ็ต] │
├────────────────────────────────────┤
│  📍 จังหวัด / ภูมิภาค              │
│  [เชียงใหม่✓] [เชียงราย] [น่าน]   │  🧠 Hick's Law — preset ลดการคิด
│  [ภาคเหนือ✓] [ภาคใต้] [อีสาน]    │
├────────────────────────────────────┤
│  💰 ช่วงราคา/คน                    │
│  ฿500 ──────●──────────── ฿20,000 │  RangeSlider สี primary
│       ฿500              ฿8,000    │  ← แสดงค่าปัจจุบัน real-time
├────────────────────────────────────┤
│  📅 ระยะเวลา                       │
│  [1-2 วัน] [3-4 วัน✓] [5-7 วัน]  │  FilterChip
│  [7+ วัน]                          │
├────────────────────────────────────┤
│  🏷️ หมวดหมู่                       │
│  [✓เดินป่า] [ดำน้ำ] [แคมปิ้ง]     │
│  [ผจญภัย] [ธรรมชาติ]               │
├────────────────────────────────────┤
│  ⭐ คะแนนรีวิว                     │
│  [4.5+] [4.0+✓] [ทั้งหมด]         │
├────────────────────────────────────┤
│  [      แสดงผล 18 ทัวร์       ]   │  🧠 Fitts's Law — เต็มกว้าง 52dp
└────────────────────────────────────┘
```

**พฤติกรรมสำคัญ:**
- เลือก chip → ตัวเลขผลลัพธ์ปรับ **real-time** ทันที
- [รีเซ็ต] → clear ได้ทีละ section ไม่ต้อง clear ทั้งหมด
- กลับมาหน้า List → **filter ยังคงอยู่** (บันทึก state ไว้)

### Loading State — Skeleton
```
┌────────────────────────────────────┐
│ ░░░░░░░░░░░░░░░░░░░░░░ h:200       │  shimmer animation
├────────────────────────────────────┤
│ ░░░░░░░░░░░░░░░        h:20        │  🧠 Skeleton > Spinner
│ ░░░░░░░░               h:16        │       รู้ว่า content กำลังมา
│ ░░░░░░░░░░░░░░░░░░     h:16        │       ไม่รู้สึกว่า app ค้าง
└────────────────────────────────────┘
```

### Empty State — ไม่พบทัวร์จาก Filter
```
┌────────────────────────────────────┐
│                                    │
│            🔍                      │
│   ไม่พบทัวร์ที่ตรงกับเงื่อนไข      │
│                                    │
│   ลองปรับตัวกรอง:                  │  🧠 Error Recovery
│   • ขยายช่วงราคา                  │       บอกวิธีแก้ชัดเจน
│   • เพิ่มจังหวัดอื่น               │       ไม่ปล่อยให้งง
│   • ลดระยะเวลาทริป                │
│                                    │
│  [ปรับตัวกรอง]   [ล้างทั้งหมด]    │
└────────────────────────────────────┘
```

---

### สรุป: จุดที่ลูกค้ามักหงุดหงิด → แก้อย่างไร

| ปัญหา | แก้ด้วย |
|-------|--------|
| พิมพ์ผิด หาไม่เจอ | Fuzzy search + Autocomplete |
| กรองแล้วไม่มีผล | Real-time count + Empty state บอกวิธีแก้ |
| Filter รีเซ็ตตอนกลับ | บันทึก filter state ไว้ใน memory |
| ไม่รู้ว่ากรองอยู่ | Badge count บน filter button |
| Scroll ยาวไม่รู้จบ | แสดง "พบ N ทัวร์" ก่อน scroll |
| โหลดช้ารู้สึก app ค้าง | Skeleton shimmer แทน spinner |
| ไม่รู้จะหาอะไร | "เลือกตามอารมณ์" mood-based search |

---

## 4. Tour Detail Screen

### Photo Gallery
```
┌─────────────────────────────────┐
│  ←                    ❤️   📤  │  ← transparent AppBar
│                                 │
│  [ภาพ full-bleed h:320]         │  ← PageView + swipe
│  ○ ● ○ ○  3/12                  │  ← dot indicator + counter
│                                 │
│  [🔥ยอดนิยม] ⭐4.9(124) 🪑3ที่! │  ← badges ซ้อนด้านล่าง
└─────────────────────────────────┘
```

### Tour Info
```
ดอยอินทนนท์ 3 วัน 2 คืน         ← h2 w800 forest
📍 เชียงใหม่                     ← caption slate-500

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[📅 3วัน] [📍เชียงใหม่] [👶12+] [👥248]
```

### Tab Navigation
```
[ข้อมูล] [แพ็กเกจ & ราคา✓] [รีวิว (124)]
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  ← underline primary
```

### Tab: แพ็กเกจ & ราคา
```
วันเดินทาง:
[12-14ม.ค.✓] [19-21ม.ค.] [26-28ม.ค.] →

เลือกแพ็กเกจ:
┌─────────────────────────────────┐
│ ○  Standard                     │
│    ฿2,900/คน  · ที่ว่าง 8        │
├─────────────────────────────────┤
│ ●  Premium ⭐แนะนำ              │  ← border-primary bg-primary/5
│    ฿3,900/คน  · ที่ว่าง 3        │
│    ✓ พักโรงแรม 4* ✓ อาหาร 3 มื้อ│
└─────────────────────────────────┘
```

### Sticky Bottom CTA
```
════════════════════════════════════
เริ่มต้น ฿2,900         [จองเลย →]
/คน                    (52dp height)
════════════════════════════════════
```

> **จิตวิทยา:** Sticky CTA เสมอ → Fitts's Law, ไม่ต้อง scroll หาปุ่ม

---

## 5. Booking Flow — UX Psychology

### Progress Bar (Sticky)
```
━━●━━━━━━━━━━━━━━━━━  step 1/6
[1]─[2]─[3]─[4]─[5]─[6]
จอง คน  อุปก คืน  สรุป จ่าย
```

- Completed step: สี primary ●
- Current: primary border กะพริบ
- Future: slate-200

> **จิตวิทยา:** Progress indicator → commitment + completion pull

### Step 1 — เลือกแพ็กเกจ

```
[ภาพทัวร์ mini h:100]  ดอยอินทนนท์
                       ⭐4.9  ฿2,900~

วันเดินทาง *
[12-14ม.ค.✓] [19-21ม.ค.] →
  ✅ ว่าง 8 ที่    หรือ  🔴 เหลือ 3 ที่

แพ็กเกจ *
○ Standard   ฿2,900  (8 ที่ว่าง)
● Premium    ฿3,900  (3 ที่ว่าง) ⭐

จำนวนผู้โดยสาร
ผู้ใหญ่   [─] 2 [+]
เด็ก      [─] 0 [+]
ทารก     [─] 0 [+]  (ฟรี)

จุดรับ *
○ เชียงใหม่ (ฟรี) · 05:30
● กรุงเทพฯ (+฿500) · 04:00

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
ยอดประมาณการ: ฿8,300      [ถัดไป →]
```

> Counter ปุ่ม [─][N][+] ขนาด 44×44dp (Fitts's Law)

### Step 2 — ผู้โดยสาร

```
ผู้โดยสาร 1/2  ████████░░░░

[✨ ใช้ข้อมูล Google]  ← ปุ่มพิเศษถ้า login (ลด friction)

คำนำหน้า *
[นาย✓] [นาง] [นางสาว]

ชื่อ-นามสกุล (ภาษาไทย) *
[ชื่อ              ] [นามสกุล         ]

ชื่อ (English)
[First             ] [Last            ]

ชื่อเล่น
[                  ]

อาหารพิเศษ *
[🍽️ปกติ✓] [🥗มังฯ] [🌱วีแกน] [☪️ฮาลาล]

▶ ผู้ติดต่อฉุกเฉิน (ไม่บังคับ)

[← กลับ]              [บันทึก + ถัดไป →]
```

> **จิตวิทยา:** "ใช้ข้อมูล Google" → ลด friction, ลด cognitive load มาก

### Step 5 — สรุป (สำคัญที่สุด)

```
ข้อมูลการจอง  [แก้ไข]
  ทัวร์: ดอยอินทนนท์ 3 วัน
  วัน:   12-14 ม.ค. 68
  จุดรับ: กรุงเทพฯ 04:00

ผู้โดยสาร 2 คน  [แก้ไข]
  1. นาย สมชาย ใจดี    🍽️
  2. นส. สมหญิง ดีดี   🥗

🎟️ มีโค้ดส่วนลด?
[SUMMER25          ] [ใช้]
✅ ประหยัด ฿975

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Premium × 2 คน        ฿7,800
จุดรับกรุงเทพฯ       +฿1,000
ส่วนลด SUMMER25       −฿975
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
ยอดรวม               ฿7,825    ← ตัวใหญ่ forest w800

🛡️ ยกเลิกฟรี 100% ก่อน 15 วัน   ← reassurance ลด anxiety

☐ ยืนยันว่าข้อมูลถูกต้อง...     ← ต้องติ๊กก่อนกด

[✓ ยืนยันและไปชำระเงิน]         ← disabled จนกว่าจะติ๊ก
```

> **จิตวิทยา:** แสดงนโยบายยกเลิก = ลด anxiety ก่อนจ่ายเงิน

### Step 6 — ชำระเงิน (Peak Experience)

```
🎉 จองสำเร็จแล้ว!
รหัส: BK-20260308-A3X
⏰ ชำระภายใน 23:59:00     ← countdown สีแดง

จะชำระเท่าไหร่?
● 💎 เต็มจำนวน ฿7,825  ⭐ แนะนำ  ← Anchoring: ชี้ว่าอันไหนดีกว่า
○ มัดจำ 30%   ฿2,348

[📱 QR Code✓]  [🏦 โอนธนาคาร]

═══════════════════════
  [QR PromptPay 250×250]
  ยอด: ฿7,825
  หมดอายุใน 29:59
  [🔄 สร้าง QR ใหม่]
═══════════════════════

อัปโหลดสลิป *
┌──────────────────────────┐
│  📷  กดเพื่ออัปโหลด      │
│      หรือถ่ายรูปสลิป     │
└──────────────────────────┘

[✅ ยืนยันการชำระเงิน]
```

### Booking Success Screen (Peak-End Rule)

```
════════════════════════════════
        🎊 confetti animation
       ✅  จองสำเร็จ!

   ขอบคุณที่เลือก Marda Tour 🌿
   เราตรวจสอบสลิปและยืนยัน
   ภายใน 1-2 ชั่วโมง

  BK-20260308-A3X

  [ดูรายละเอียดการจอง]
  [กลับหน้าหลัก]
════════════════════════════════
```

> **Peak-End Rule:** ทำให้ ending น่าจดจำ → บอกต่อ

---

## 6. Bookings List Screen

### Status Filter
```
[ทั้งหมด (5)] [รอชำระ (1)] [ยืนยัน (2)] [เสร็จ (1)] [ยกเลิก (1)]
```

### BookingCard
```
┌────────────────────────────────┐
│ BK-20260308-A3X                │  ← monospace, slate-400
│ ดอยอินทนนท์ 3 วัน              │  ← h3 bold
│ 📅 12-14 ม.ค. 68 · 👥 2 คน    │
│ ฿7,825                         │
│                    [🟡 รอชำระ] │  ← status badge ขวา
├────────────────────────────────┤
│ ⏰ ชำระภายใน 22:45:11          │  ← countdown (ถ้า pending)
│ [ชำระเงินเดี๋ยวนี้]            │  ← ElevatedButton แดง/primary
└────────────────────────────────┘
```

**Status Badge Colors:**
- 🟡 รอชำระ: `amber50` bg + amber text
- 🟢 ยืนยันแล้ว: `green50` bg + success text
- 🔵 เสร็จสิ้น: `indigo50` bg + indigo text
- 🔴 ยกเลิก: `red50` bg + error text

---

## 7. Booking Detail Screen

```
AppBar: ← BK-20260308-A3X

🟡 รอชำระเงิน                     ← Status hero badge ใหญ่

[ภาพทัวร์ h:140 rounded-2xl]
ดอยอินทนนท์ 3 วัน 2 คืน
📅 12-14 มกราคม 2569
📍 จุดรับ: กรุงเทพฯ · 04:00

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
ผู้โดยสาร (ExpansionTile)
  ▶ 1. นาย สมชาย ใจดี   🍽️ปกติ
  ▶ 2. นส. สมหญิง ดีดี  🥗มังฯ

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
การชำระเงิน
  ยอดรวม       ฿7,825
  ชำระแล้ว     ฿0       ← สี slate
  ค้างชำระ     ฿7,825   ← สี primary bold

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
[📞 ติดต่อ Marda]  [🔗 แชร์]

[💳 ชำระเงินเดี๋ยวนี้]       ← ถ้า pending
[⭐ เขียนรีวิวทริปนี้]       ← ถ้า completed + ยังไม่รีวิว
[❌ ยกเลิกการจอง]           ← ถ้า confirmed (subtle, ขนาดเล็ก)
```

---

## 8. Write Review Screen

```
AppBar: ← เขียนรีวิว

🗺️ ดอยอินทนนท์ 3 วัน 2 คืน    ← trip_name chip สี primary/10

ให้คะแนนทริปนี้ *
☆ ☆ ☆ ☆ ☆  ← tap → ★ สี amber, HapticFeedback.lightImpact()

ชื่อของคุณ *
[สมชาย ใจดี    ]  [avatar 32px]   ← prefill Google name

รีวิวของคุณ *
┌──────────────────────────────┐
│ เล่าประสบการณ์ของคุณ...      │  ← min 3 lines
│                              │
└──────────────────────────────┘

เพิ่มรูปถ่าย (ไม่บังคับ)
[+ เพิ่ม] [รูป1 ✕] [รูป2 ✕]    ← max 3 รูป

[ส่งรีวิว]                       ← disabled จนกว่าจะ ★ + กรอกครบ

──── หลัง submit ────
✅ ขอบคุณสำหรับรีวิว!
   รีวิวจะแสดงหลังได้รับการอนุมัติ
   (push notification เมื่อ approve)
```

> **จิตวิทยา:** Reciprocity — เราให้ทริปดีๆ มาก่อน, ผู้ใช้รู้สึกอยากตอบแทนด้วยรีวิว

---

## 9. Profile Screen

```
AppBar: โปรไฟล์ของฉัน

┌────────────────────────────────┐
│  [avatar 64]  สมชาย ใจดี       │
│               somchai@...      │
│  ────────────────────────────  │
│  ความสมบูรณ์ 75%               │
│  [████████░░░░]                 │  ← LinearProgressIndicator primary
└────────────────────────────────┘

ข้อมูลส่วนตัว
  ชื่อ (TH) / (EN)
  เบอร์โทร
  วันเกิด [DatePicker]
  สัญชาติ
  เลขบัตร/Passport

[💾 บันทึก]

━━━━━━━━━━━━━━━━
การจองล่าสุด
  [BookingCard mini] × 3
  [ดูทั้งหมด →]

━━━━━━━━━━━━━━━━
  ❓ ศูนย์ช่วยเหลือ      →
  ℹ️ เกี่ยวกับเรา         →
  🌐 ภาษา (TH | EN)      →
  🔔 การแจ้งเตือน         →
━━━━━━━━━━━━━━━━
[🚪 ออกจากระบบ]           ← TextButton สีแดง ขนาดเล็ก (ไม่ล่อตาผิด tap)
```

---

## 10. Login Screen

### View 1: เลือกวิธี
```
                🌿 Marda Tour

  ┌─ ทำไมต้องเข้าสู่ระบบ? ─────────────┐
  │ ✓ autofill ชื่อจาก Google          │  ← bg: green-50
  │ ✓ บันทึกประวัติการจอง              │
  │ ✓ รับแจ้งเตือนสถานะทันที           │
  └──────────────────────────────────┘

  [G  ยืนยันด้วย Google — ฟรี]         ← border-2, hover primary
              ─── หรือ ───
  [✉️  เข้าสู่ระบบด้วย Email]

  🔒 ปลอดภัย · ไม่มีค่าใช้จ่าย
```

### View 2: Email Form
```
  [เข้าสู่ระบบ]  [สมัครสมาชิก]     ← toggle pill

  อีเมล *
  [you@example.com             ]

  รหัสผ่าน *
  [••••••••••••      ] [👁]

  (register only) ยืนยันรหัสผ่าน *
  [••••••••••••      ]

  [เข้าสู่ระบบ / สมัครสมาชิก]        ← primary ElevatedButton

  ← กลับ              ลืมรหัสผ่าน?
```

### View 3: OTP
```
              ✉️  (circle icon bg:primary/10)
         ตรวจสอบอีเมลของคุณ
    เราส่งรหัสไปที่ you@example.com

  [ 3 ][ 1 ][ 4 ][ 1 ][ 5 ][ 9 ]    ← 6 boxes, 44×52dp each
  box ที่กรอกแล้ว: border-primary bg-primary/5

  ส่งอีกครั้งได้ใน 58s
  (หรือ) [ส่งรหัสใหม่]

  [ยืนยัน OTP]                        ← disabled จนกว่าจะครบ 6 หลัก

  ← แก้ไขอีเมล
```

---

## 11. Component Specs (สอดคล้อง client-web)

### Colors
```
forest  #1A3C2E  AppBar, heading text
primary #2D7D46  buttons, active state, price
leaf    #3D9A5C  icon secondary, highlight
mist    #F0F5F1  scaffold background
amber   #FBBC05  stars ★, early bird

slate-100 #F1F5F9  card border, chip bg
slate-400 #94A3B8  placeholder, caption
slate-600 #475569  body text
```

### Radius (ตาม web)
```
rounded-lg    8dp   → input, small button
rounded-xl    12dp  → chips, small card
rounded-2xl   16dp  → card (most common)
rounded-3xl   24dp  → review card, bottom sheet
rounded-full  999dp → avatar, badge pill
```

### Button Heights (Fitts's Law — ≥ 44dp)
```
ElevatedButton (primary CTA)  : height 52dp, full-width
OutlinedButton (secondary)    : height 48dp
TextButton (tertiary)          : height 44dp (min)
IconButton                     : 44×44dp
Counter [─][N][+]              : 44×44dp each
```

### Spacing (Tailwind → Flutter)
```
p-2  = 8dp
p-4  = 16dp
p-6  = 24dp
p-8  = 32dp
gap-4 = SizedBox(height/width: 16)
```

---

## 12. Micro-interactions

| ตำแหน่ง | Interaction | Library |
|---------|------------|---------|
| Star rating tap | HapticFeedback.lightImpact() + scale 1.3 → 1.0 | AnimationController |
| Booking success | Confetti burst + slide-up card | confetti package |
| OTP box fill | ProgressIndicator pulse | AnimatedContainer |
| Card press | InkWell splash + scale 0.97 | GestureDetector |
| Pull to refresh | RefreshIndicator สี primary | RefreshIndicator |
| Page transition | SlideTransition ซ้าย→ขวา | GoRouter transitions |
| Skeleton loading | Shimmer effect | shimmer package |
| Toast/Snackbar | ScaffoldMessenger bottom | SnackBar |
| Countdown | Flip card number | AnimatedSwitcher |

---

## 13. Accessibility

- font scale: ใช้ `textScaleFactor` รองรับ system font size
- Contrast: text บน background ≥ 4.5:1 (WCAG AA)
- Semantic labels บน IconButton ทุกปุ่ม
- Image: semanticLabel บน CachedNetworkImage
- Touch target: ≥ 44×44dp ทุก interactive element
