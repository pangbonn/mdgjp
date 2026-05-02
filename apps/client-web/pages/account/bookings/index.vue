<template>
  <div class="min-h-screen bg-background-light">

    <!-- Page header -->
    <div class="bg-forest text-white py-8 px-4">
      <div class="max-w-5xl mx-auto">
        <h1 class="text-2xl font-bold">ประวัติการจอง</h1>
        <p class="text-white/60 text-sm mt-0.5">ติดตามสถานะและรายละเอียดการจองของคุณ</p>
      </div>
    </div>

    <div class="max-w-5xl mx-auto px-4 py-8 flex gap-6 items-start">

      <!-- Sidebar -->
      <aside class="w-64 shrink-0 hidden md:block">
        <div class="bg-white rounded-2xl border border-slate-100 shadow-sm p-5 text-center mb-4">
          <div class="w-16 h-16 rounded-full bg-primary/10 flex items-center justify-center mx-auto mb-3">
            <img v-if="avatarUrl" :src="avatarUrl" class="w-full h-full rounded-full object-cover" referrerpolicy="no-referrer" />
            <User v-else class="w-7 h-7 text-primary/60" />
          </div>
          <p class="font-bold text-forest text-sm">{{ displayName || 'ผู้ใช้งาน' }}</p>
          <p class="text-slate-400 text-xs mt-0.5 truncate">{{ userEmail }}</p>
        </div>
        <nav class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
          <NuxtLink to="/account/profile" class="flex items-center gap-3 px-4 py-3.5 text-sm font-medium border-b border-slate-50 text-slate-600 hover:bg-mist transition">
            <UserCircle class="w-4 h-4" /> ข้อมูลส่วนตัว
          </NuxtLink>
          <NuxtLink to="/account/bookings" class="flex items-center gap-3 px-4 py-3.5 text-sm font-medium border-b border-slate-50 text-primary bg-primary/5 border-l-2 border-l-primary transition">
            <CalendarDays class="w-4 h-4" /> ประวัติการจอง
          </NuxtLink>
          <button class="w-full flex items-center gap-3 px-4 py-3.5 text-sm font-medium text-red-500 hover:bg-red-50 transition" @click="handleSignOut">
            <LogOut class="w-4 h-4" /> ออกจากระบบ
          </button>
        </nav>
      </aside>

      <!-- Main -->
      <div class="flex-1 min-w-0">
        <div class="flex gap-2 flex-wrap mb-5">
          <button v-for="f in FILTERS" :key="f.value"
            class="px-4 py-1.5 rounded-full text-sm font-bold transition"
            :class="activeFilter === f.value ? 'bg-primary text-white shadow-sm' : 'bg-white border border-slate-200 text-slate-500 hover:border-primary hover:text-primary'"
            @click="activeFilter = f.value">
            {{ f.label }}
            <span v-if="f.value === 'all'" class="ml-1 text-xs opacity-70">({{ bookings.length }})</span>
          </button>
        </div>

        <div v-if="loading" class="bg-white rounded-2xl border border-slate-100 shadow-sm p-12 flex justify-center">
          <span class="loading loading-spinner loading-lg text-primary" />
        </div>

        <div v-else-if="filtered.length === 0" class="bg-white rounded-2xl border border-slate-100 shadow-sm py-16 text-center text-slate-400">
          <CalendarDays class="w-12 h-12 mx-auto mb-4 opacity-25" />
          <p class="font-bold">ไม่พบการจอง</p>
          <NuxtLink to="/tours" class="mt-3 inline-block text-primary text-sm font-bold hover:underline">จองทัวร์ →</NuxtLink>
        </div>

        <div v-else class="space-y-4">
          <div v-for="b in filtered" :key="b.id" class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
            <div class="flex items-center gap-3 px-5 py-3 bg-slate-50 border-b border-slate-100">
              <span class="text-xs font-mono text-slate-500">#{{ b.booking_code }}</span>
              <span class="text-xs font-bold px-2.5 py-0.5 rounded-full" :class="STATUS_MAP[b.status]?.cls">
                {{ STATUS_MAP[b.status]?.label ?? b.status }}
              </span>
              <span class="ml-auto text-xs text-slate-400">จองเมื่อ {{ thaiDate(b.created_at) }}</span>
            </div>
            <div class="flex gap-4 p-5">
              <img :src="b.packages?.tours?.cover_image_url || DEFAULT_IMG" class="w-24 h-24 rounded-xl object-cover shrink-0"
                @error="(e) => ((e.target as HTMLImageElement).src = DEFAULT_IMG)" />
              <div class="flex-1 min-w-0">
                <p class="font-bold text-forest text-base leading-snug">{{ b.packages?.tours?.title_th ?? '—' }}</p>
                <div class="flex flex-wrap gap-x-4 gap-y-1 mt-1.5 text-xs text-slate-500">
                  <span class="flex items-center gap-1"><MapPin class="w-3 h-3 shrink-0" />{{ b.packages?.tours?.location ?? '—' }}</span>
                  <span class="flex items-center gap-1"><Package class="w-3 h-3 shrink-0" />{{ b.packages?.name }}</span>
                  <span class="flex items-center gap-1"><CalendarDays class="w-3 h-3 shrink-0" />
                    {{ b.packages ? `${thaiDate(b.packages.departure_date)} – ${thaiDate(b.packages.return_date)}` : '—' }}
                  </span>
                  <span class="flex items-center gap-1"><Users class="w-3 h-3 shrink-0" />{{ b.num_adults + b.num_children + b.num_infants }} คน</span>
                </div>
                <div class="mt-3 flex items-end justify-between flex-wrap gap-3">
                  <div>
                    <p class="text-xs text-slate-400 mb-0.5">ยอดรวมทั้งหมด</p>
                    <p class="text-xl font-black text-forest">฿{{ Number(b.total_price).toLocaleString() }}</p>
                  </div>
                  <div class="flex flex-wrap gap-2">
                    <span v-for="p in b.payments" :key="p.id"
                      class="text-xs px-3 py-1 rounded-full font-medium flex items-center gap-1"
                      :class="PAY_STATUS[p.status]?.cls ?? 'bg-slate-100 text-slate-500'">
                      <CreditCard class="w-3 h-3 shrink-0" />
                      {{ PAY_TYPE[p.payment_type] }} ฿{{ Number(p.amount).toLocaleString() }} · {{ PAY_STATUS[p.status]?.label }}
                    </span>
                    <span v-if="!b.payments?.length" class="text-xs text-slate-400">ยังไม่มีการชำระ</span>
                  </div>
                </div>
              </div>
            </div>
            <div class="border-t border-slate-100 divide-y divide-slate-50">
              <div class="px-5 py-2.5 flex justify-between items-center">
                <button class="text-sm font-bold text-primary hover:underline flex items-center gap-1" @click="openDetail(b.id)">
                  ดูรายละเอียด / ตั๋ว →
                </button>
              </div>
              <div v-if="b.status === 'pending'" class="px-5 py-3 bg-amber-50 flex items-center justify-between gap-3">
                <p class="text-xs text-amber-700 font-medium flex items-center gap-1.5"><AlertCircle class="w-4 h-4 shrink-0" />รอชำระมัดจำ</p>
                <NuxtLink :to="`/payment/${b.id}`" class="text-xs font-bold bg-amber-500 hover:bg-amber-600 text-white px-4 py-1.5 rounded-lg transition shrink-0">ชำระเงิน →</NuxtLink>
              </div>
              <div v-else-if="b.status === 'confirmed'" class="px-5 py-3 bg-blue-50 flex items-center justify-between gap-3">
                <p class="text-xs text-blue-700 font-medium flex items-center gap-1.5"><CheckCircle class="w-4 h-4 shrink-0" />ยืนยันแล้ว</p>
                <NuxtLink :to="`/payment/${b.id}`" class="text-xs font-bold bg-blue-500 hover:bg-blue-600 text-white px-4 py-1.5 rounded-lg transition shrink-0">ชำระส่วนที่เหลือ →</NuxtLink>
              </div>
              <div v-else-if="b.status === 'completed'" class="px-5 py-3 bg-green-50 flex items-center justify-between gap-3">
                <p class="text-xs text-green-700 font-medium flex items-center gap-1.5">
                  <CheckCircle2 class="w-4 h-4 shrink-0" />ทริปเสร็จสิ้น
                </p>
                <button
                  class="text-xs font-bold bg-amber-400 hover:bg-amber-500 text-white px-4 py-1.5 rounded-lg transition shrink-0 flex items-center gap-1.5"
                  @click="openDetail(b.id, 'review')"
                >
                  <Star class="w-3.5 h-3.5" /> เขียนรีวิว
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Mobile bottom nav -->
    <div class="md:hidden fixed bottom-0 inset-x-0 bg-white border-t border-slate-100 flex text-xs">
      <NuxtLink to="/account/profile" class="flex-1 flex flex-col items-center py-2.5 gap-0.5 text-slate-400"><UserCircle class="w-5 h-5" /><span>โปรไฟล์</span></NuxtLink>
      <NuxtLink to="/account/bookings" class="flex-1 flex flex-col items-center py-2.5 gap-0.5 text-primary"><CalendarDays class="w-5 h-5" /><span>การจอง</span></NuxtLink>
      <button class="flex-1 flex flex-col items-center py-2.5 gap-0.5 text-red-400" @click="handleSignOut"><LogOut class="w-5 h-5" /><span>ออกจากระบบ</span></button>
    </div>

    <!-- ═══════════ BOOKING DETAIL DIALOG ═══════════ -->
    <Teleport to="body">
      <Transition name="dialog">
        <div v-if="showDetail" class="fixed inset-0 z-50 flex items-end sm:items-center justify-center">
          <div class="absolute inset-0 bg-black/50" @click="closeDetail" />
          <div class="relative w-full sm:max-w-lg max-h-[92dvh] sm:max-h-[88vh] bg-white sm:rounded-2xl rounded-t-3xl flex flex-col overflow-hidden shadow-2xl">

            <!-- Dialog header -->
            <div class="flex items-center justify-between px-5 py-4 border-b border-slate-100 shrink-0">
              <div>
                <p class="font-bold text-forest text-base">รายละเอียดการจอง</p>
                <p v-if="detail" class="font-mono text-xs text-slate-400">#{{ detail.booking_code }}</p>
              </div>
              <div class="flex items-center gap-2">
                <span v-if="detail" class="text-xs font-bold px-2.5 py-1 rounded-full" :class="STATUS_MAP[detail.status]?.cls">
                  {{ STATUS_MAP[detail.status]?.label ?? detail.status }}
                </span>
                <button class="w-8 h-8 rounded-full bg-slate-100 hover:bg-slate-200 flex items-center justify-center transition" @click="closeDetail">
                  <X class="w-4 h-4 text-slate-500" />
                </button>
              </div>
            </div>

            <!-- Loading -->
            <div v-if="detailLoading" class="flex-1 flex items-center justify-center">
              <span class="loading loading-spinner loading-lg text-primary" />
            </div>

            <template v-else-if="detail">
              <!-- Tab bar -->
              <div class="flex border-b border-slate-100 shrink-0 bg-white">
                <button v-for="tab in tabs" :key="tab.id"
                  class="flex-1 py-3 text-xs font-bold transition border-b-2 flex items-center justify-center gap-1"
                  :class="activeTab === tab.id ? 'border-primary text-primary' : 'border-transparent text-slate-400 hover:text-slate-600'"
                  @click="activeTab = tab.id">
                  <component :is="tab.icon" class="w-3.5 h-3.5" />{{ tab.label }}
                </button>
              </div>

              <!-- Scrollable content -->
              <div class="flex-1 overflow-y-auto">

                <!-- ─── TAB: ข้อมูล ─────────────────────────────── -->
                <div v-show="activeTab === 'info'" class="p-5 space-y-5">
                  <div class="space-y-2 text-sm">
                    <div class="flex justify-between">
                      <span class="text-slate-500">ทัวร์</span>
                      <span class="font-medium text-forest text-right max-w-[60%]">{{ detail.packages?.tours?.title_th }}</span>
                    </div>
                    <div class="flex justify-between">
                      <span class="text-slate-500">แพ็คเกจ</span>
                      <span class="font-medium text-forest">{{ detail.packages?.name }}</span>
                    </div>
                    <div class="flex justify-between">
                      <span class="text-slate-500">วันเดินทาง</span>
                      <span class="font-medium text-forest">{{ thaiDate(detail.packages?.departure_date ?? '') }} – {{ thaiDate(detail.packages?.return_date ?? '') }}</span>
                    </div>
                    <div class="flex justify-between border-t border-slate-100 pt-2">
                      <span class="font-bold text-slate-600">ยอดรวม</span>
                      <span class="font-black text-primary text-base">฿{{ Number(detail.total_price).toLocaleString() }}</span>
                    </div>
                  </div>
                  <div v-if="inclusions.length">
                    <p class="text-xs font-bold text-slate-400 uppercase tracking-wider mb-2 flex items-center gap-1.5"><CheckCircle2 class="w-3.5 h-3.5 text-green-500" />รวมในราคา</p>
                    <ul class="space-y-1">
                      <li v-for="inc in inclusions" :key="inc" class="flex items-start gap-2 text-sm text-slate-600"><Check class="w-4 h-4 text-green-500 shrink-0 mt-0.5" />{{ inc }}</li>
                    </ul>
                  </div>
                  <div v-if="exclusions.length">
                    <p class="text-xs font-bold text-slate-400 uppercase tracking-wider mb-2 flex items-center gap-1.5"><XCircle class="w-3.5 h-3.5 text-red-400" />ไม่รวมในราคา</p>
                    <ul class="space-y-1">
                      <li v-for="exc in exclusions" :key="exc" class="flex items-start gap-2 text-sm text-slate-500"><X class="w-4 h-4 text-red-400 shrink-0 mt-0.5" />{{ exc }}</li>
                    </ul>
                  </div>
                  <div>
                    <p class="text-xs font-bold text-slate-400 uppercase tracking-wider mb-2 flex items-center gap-1.5"><Users class="w-3.5 h-3.5 text-primary" />ผู้เดินทาง</p>
                    <div class="space-y-2">
                      <div v-for="(t, i) in detailTravelers" :key="t.id" class="flex items-center gap-3 p-3 bg-slate-50 rounded-xl">
                        <div class="w-7 h-7 rounded-full bg-primary/10 flex items-center justify-center text-primary text-xs font-bold shrink-0">{{ i+1 }}</div>
                        <div class="flex-1 min-w-0">
                          <p class="text-sm font-medium text-forest">{{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}</p>
                          <p v-if="t.first_name_en" class="text-xs text-slate-400 font-mono">{{ t.first_name_en }} {{ t.last_name_en }}</p>
                        </div>
                        <div class="text-right shrink-0">
                          <p class="text-xs text-slate-400">{{ t.age_type === 'adult' ? 'ผู้ใหญ่' : t.age_type === 'child' ? 'เด็ก' : 'ทารก' }}</p>
                          <p v-if="t.seat_preference" class="text-xs font-mono text-primary font-bold">🪑 {{ t.seat_preference }}</p>
                        </div>
                      </div>
                    </div>
                  </div>
                  <div>
                    <p class="text-xs font-bold text-slate-400 uppercase tracking-wider mb-2 flex items-center gap-1.5"><CreditCard class="w-3.5 h-3.5 text-primary" />ประวัติการชำระ</p>
                    <div v-if="!detail.payments?.length" class="text-slate-400 text-sm">ยังไม่มีรายการชำระ</div>
                    <div v-else class="space-y-2">
                      <div v-for="p in detail.payments" :key="p.id" class="flex items-center justify-between p-3 bg-slate-50 rounded-xl text-sm">
                        <div>
                          <p class="font-medium text-forest">{{ PAY_TYPE[p.payment_type] ?? p.payment_type }}</p>
                          <p class="text-xs text-slate-400">{{ PAY_METHOD[p.payment_method] ?? p.payment_method }}</p>
                        </div>
                        <div class="text-right">
                          <p class="font-bold text-forest">฿{{ Number(p.amount).toLocaleString() }}</p>
                          <span class="text-xs font-medium px-2 py-0.5 rounded-full" :class="PAY_STATUS[p.status]?.cls">{{ PAY_STATUS[p.status]?.label ?? p.status }}</span>
                        </div>
                      </div>
                    </div>
                  </div>
                </div>

                <!-- ─── TAB: ที่นั่ง ─────────────────────────────── -->
                <div v-show="activeTab === 'seat'" class="p-5 space-y-4">

                  <!-- Pickup point info -->
                  <div v-if="detail.pickup_point" class="bg-amber-50 border border-amber-200 rounded-xl px-4 py-3 space-y-1.5">
                    <p class="text-xs font-bold text-amber-800 flex items-center gap-1.5">
                      <MapPin class="w-3.5 h-3.5" />จุดนัดรับ
                    </p>
                    <p class="text-sm font-bold text-amber-900">{{ detail.pickup_point.name }}</p>
                    <p v-if="detail.pickup_point.address" class="text-xs text-amber-700">{{ detail.pickup_point.address }}</p>
                    <p v-if="detail.pickup_point.pickup_time" class="text-xs text-amber-700 flex items-center gap-1">
                      <Clock class="w-3 h-3 shrink-0" />เวลารับ {{ detail.pickup_point.pickup_time.slice(0, 5) }} น.
                    </p>
                    <a v-if="detail.pickup_point.map_url" :href="detail.pickup_point.map_url" target="_blank" rel="noopener"
                      class="text-xs text-blue-600 underline flex items-center gap-1">
                      <ExternalLink class="w-3 h-3" />ดูแผนที่
                    </a>
                  </div>
                  <div v-else-if="detail.is_walk_in" class="bg-slate-50 border border-slate-200 rounded-xl px-4 py-3 text-xs text-slate-600">
                    <p class="font-bold flex items-center gap-1.5"><MapPin class="w-3.5 h-3.5" />Walk-in / พบที่จุดนัดหมายหลัก</p>
                  </div>

                  <!-- Info banner -->
                  <div class="bg-blue-50 border border-blue-100 rounded-xl px-4 py-3 text-xs text-blue-700 flex items-start gap-2">
                    <span class="shrink-0 mt-0.5">ℹ️</span>
                    <span>เลือกที่นั่งที่ต้องการล่วงหน้าได้เลย ทีมงานจะพยายามจัดให้ตามความต้องการ เมื่อจัดรถตู้เรียบร้อยแล้ว</span>
                  </div>

                  <!-- Traveler selector -->
                  <div>
                    <p class="text-xs text-slate-500 mb-2 font-bold">เลือกที่นั่งให้:</p>
                    <div class="flex flex-wrap gap-2">
                      <button v-for="(t, i) in detailTravelers" :key="t.id"
                        class="px-3 py-2 rounded-xl text-xs font-bold transition border"
                        :class="selectedTravelerIdx === i
                          ? 'bg-primary text-white border-primary shadow-sm'
                          : 'bg-white text-slate-600 border-slate-200 hover:border-primary hover:text-primary'"
                        @click="selectedTravelerIdx = i">
                        {{ t.nickname || t.first_name_th }}
                        <span v-if="getPrefFor(t.id)" class="ml-1.5 px-1.5 py-0.5 rounded bg-white/25 text-[10px]">{{ getPrefFor(t.id) }}</span>
                      </button>
                    </div>
                    <p class="text-xs text-slate-400 mt-2">
                      กดที่นั่งด้านล่างเพื่อระบุความต้องการให้
                      <strong class="text-forest">{{ detailTravelers[selectedTravelerIdx]?.nickname || detailTravelers[selectedTravelerIdx]?.first_name_th }}</strong>
                    </p>
                  </div>

                  <!-- Legend -->
                  <div class="flex items-center gap-3 text-xs text-slate-500 flex-wrap">
                    <span class="flex items-center gap-1.5"><span class="w-5 h-5 rounded bg-green-50 border border-green-300 inline-block" />ว่าง</span>
                    <span class="flex items-center gap-1.5"><span class="w-5 h-5 rounded bg-primary inline-block" />ฉันเลือก</span>
                    <span class="flex items-center gap-1.5"><span class="w-5 h-5 rounded bg-blue-100 border border-blue-200 inline-block" />กลุ่มของฉัน</span>
                    <span class="flex items-center gap-1.5"><span class="w-5 h-5 rounded bg-slate-200 border border-slate-300 inline-block" />จองแล้ว</span>
                  </div>

                  <!-- Van seat map — Thai right-hand drive layout -->
                  <div class="bg-slate-50 rounded-2xl p-4">
                    <!-- Front / driver -->
                    <div class="flex items-center justify-center gap-2 mb-3 pb-3 border-b border-slate-200">
                      <div class="flex items-center gap-1.5">
                        <div class="w-9 h-9 rounded-lg bg-slate-300 flex items-center justify-center text-base">👨‍✈️</div>
                        <span class="text-xs text-slate-400">คนขับ</span>
                      </div>
                    </div>
                    <!-- Column labels -->
                    <div class="flex items-center justify-center mb-2 gap-1">
                      <div class="w-[88px] text-center text-[10px] font-bold text-slate-400 tracking-wide">ซ้าย</div>
                      <div class="w-5" />
                      <div class="w-[88px] text-center text-[10px] font-bold text-slate-400 tracking-wide">ขวา</div>
                    </div>
                    <!-- Rows -->
                    <div class="space-y-2">
                      <template v-for="(rowDef, ri) in VAN_LAYOUT" :key="ri">
                        <!-- Back row: full width, no aisle -->
                        <div v-if="rowDef.backFull" class="pt-2 mt-1 border-t border-slate-200">
                          <p class="text-[10px] text-slate-400 text-center mb-2">— แถวหลัง —</p>
                          <div class="flex gap-1.5 justify-center">
                            <button v-for="num in rowDef.backFull" :key="num"
                              class="w-11 h-12 rounded-xl transition border-2 flex flex-col items-center justify-center select-none gap-0.5"
                              :class="prefSeatClass(String(num))"
                              @click="selectPrefSeat(String(num))">
                              <span class="text-[9px] font-mono leading-none opacity-60">{{ num }}</span>
                              <span v-if="isMyCurrentSeat(String(num))" class="text-xs font-bold leading-none">✓</span>
                              <span v-else-if="getSeatOccupant(String(num))" class="text-[8px] leading-tight text-center max-w-[40px] px-0.5 truncate font-medium">{{ getSeatOccupant(String(num)) }}</span>
                            </button>
                          </div>
                        </div>
                        <!-- Normal row: left seats | aisle | right seats -->
                        <div v-else class="flex items-center gap-1 justify-center">
                          <!-- Left side -->
                          <div class="w-[88px] flex gap-1 justify-end">
                            <button v-for="num in rowDef.left" :key="num"
                              class="w-11 h-12 rounded-xl transition border-2 flex flex-col items-center justify-center select-none gap-0.5"
                              :class="prefSeatClass(String(num))"
                              @click="selectPrefSeat(String(num))">
                              <span class="text-[9px] font-mono leading-none opacity-60">{{ num }}</span>
                              <span v-if="isMyCurrentSeat(String(num))" class="text-xs font-bold leading-none">✓</span>
                              <span v-else-if="getSeatOccupant(String(num))" class="text-[8px] leading-tight text-center max-w-[40px] px-0.5 truncate font-medium">{{ getSeatOccupant(String(num)) }}</span>
                            </button>
                            <!-- Placeholder when left is empty -->
                            <div v-if="!rowDef.left.length" class="w-11 h-12 rounded-xl border-2 border-dashed border-slate-200 bg-slate-100/50" />
                          </div>
                          <!-- Aisle -->
                          <div class="w-5 flex items-center justify-center self-stretch">
                            <div class="h-full w-px border-l-2 border-dashed border-slate-300" />
                          </div>
                          <!-- Right side -->
                          <div class="w-[88px] flex gap-1 justify-start">
                            <button v-for="num in rowDef.right" :key="num"
                              class="w-11 h-12 rounded-xl transition border-2 flex flex-col items-center justify-center select-none gap-0.5"
                              :class="prefSeatClass(String(num))"
                              @click="selectPrefSeat(String(num))">
                              <span class="text-[9px] font-mono leading-none opacity-60">{{ num }}</span>
                              <span v-if="isMyCurrentSeat(String(num))" class="text-xs font-bold leading-none">✓</span>
                              <span v-else-if="getSeatOccupant(String(num))" class="text-[8px] leading-tight text-center max-w-[40px] px-0.5 truncate font-medium">{{ getSeatOccupant(String(num)) }}</span>
                            </button>
                          </div>
                        </div>
                      </template>
                    </div>
                    <!-- Back indicator -->
                    <div class="mt-3 pt-3 border-t border-slate-200 text-center">
                      <span class="text-xs text-slate-400">ท้ายรถ</span>
                    </div>
                  </div>

                  <!-- Save preferences -->
                  <div v-if="hasPendingPrefs" class="space-y-2">
                    <p v-if="seatError" class="text-red-500 text-xs text-center">{{ seatError }}</p>
                    <button
                      class="w-full bg-primary text-white font-bold py-3.5 rounded-xl text-sm hover:bg-leaf transition disabled:opacity-50 flex items-center justify-center gap-2"
                      :disabled="savingSeats"
                      @click="savePreferences">
                      <span v-if="savingSeats" class="inline-block w-4 h-4 border-2 border-white/40 border-t-white rounded-full animate-spin" />
                      บันทึกความต้องการที่นั่ง
                    </button>
                  </div>
                  <div v-else-if="allPrefsSet" class="bg-green-50 rounded-xl p-3 text-center text-green-700 text-sm font-medium flex items-center justify-center gap-2">
                    <CheckCircle2 class="w-4 h-4" />บันทึกความต้องการที่นั่งครบแล้ว
                  </div>
                </div>

                <!-- ─── TAB: ตั๋ว ───────────────────────────────── -->
                <div v-show="activeTab === 'ticket'" class="p-5 space-y-4">
                  <div v-if="!isDetailConfirmed" class="text-center py-10 text-slate-400">
                    <Ticket class="w-12 h-12 mx-auto mb-3 opacity-30" />
                    <p class="font-medium">ตั๋วจะออกหลังการชำระเงินได้รับการยืนยัน</p>
                  </div>
                  <template v-else>
                    <div v-for="(t, i) in detailTravelers" :key="t.id" class="border border-slate-200 rounded-2xl overflow-hidden shadow-sm">
                      <div class="bg-gradient-to-r from-forest to-leaf px-4 py-3 text-white">
                        <div class="flex items-start justify-between">
                          <div>
                            <div class="text-[10px] opacity-60 uppercase tracking-widest">Marda Tour · Travel Voucher</div>
                            <div class="font-bold text-lg mt-0.5">{{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}</div>
                            <div v-if="t.first_name_en" class="text-xs opacity-70 font-mono">{{ t.first_name_en }} {{ t.last_name_en }}</div>
                          </div>
                          <div class="text-right shrink-0 space-y-1">
                            <div class="font-mono text-xs bg-white/20 px-2 py-0.5 rounded-full">{{ detail.booking_code }}</div>
                            <div class="text-[10px] opacity-60">ใบที่ {{ i+1 }}/{{ detailTravelers.length }}</div>
                            <div v-if="t.seat_preference" class="text-xs font-bold bg-white/20 px-2 py-0.5 rounded-full">🪑 {{ t.seat_preference }}</div>
                          </div>
                        </div>
                      </div>
                      <div class="flex">
                        <div class="flex-1 p-4 space-y-3">
                          <div class="grid grid-cols-2 gap-3 text-xs">
                            <div>
                              <div class="text-slate-400 uppercase tracking-wider text-[10px] font-semibold mb-0.5">วันออกเดินทาง</div>
                              <div class="font-semibold text-forest text-sm">{{ thaiDate(detail.packages?.departure_date ?? '') }}</div>
                            </div>
                            <div>
                              <div class="text-slate-400 uppercase tracking-wider text-[10px] font-semibold mb-0.5">วันกลับ</div>
                              <div class="font-semibold text-forest text-sm">{{ thaiDate(detail.packages?.return_date ?? '') }}</div>
                            </div>
                          </div>
                          <div class="flex items-center gap-2 flex-wrap">
                            <span class="px-2 py-0.5 rounded-full text-xs font-semibold"
                              :class="t.age_type === 'adult' ? 'bg-blue-100 text-blue-700' : t.age_type === 'child' ? 'bg-green-100 text-green-700' : 'bg-pink-100 text-pink-700'">
                              {{ t.age_type === 'adult' ? 'ผู้ใหญ่' : t.age_type === 'child' ? 'เด็ก' : 'ทารก' }}
                            </span>
                            <span v-if="t.id_card_number" class="font-mono text-xs text-slate-500">{{ t.id_card_number }}</span>
                            <span v-if="t.passport_number" class="font-mono text-xs text-slate-500">{{ t.passport_number }}</span>
                          </div>
                          <div v-if="t.special_food && t.special_food !== 'none'" class="bg-amber-50 border border-amber-100 rounded-lg px-3 py-2 text-xs text-amber-800">
                            🍽 {{ FOOD_MAP[t.special_food] ?? t.special_food }}<span v-if="t.food_allergy_detail"> — {{ t.food_allergy_detail }}</span>
                          </div>
                        </div>
                        <div class="w-px border-l-2 border-dashed border-slate-200 my-3" />
                        <div class="w-32 flex flex-col items-center justify-center p-3 gap-1">
                          <img v-if="t.qrDataUrl" :src="t.qrDataUrl" alt="QR" class="w-24 h-24" />
                          <div v-else class="w-24 h-24 bg-slate-100 rounded-lg flex items-center justify-center"><QrCode class="w-8 h-8 text-slate-300" /></div>
                          <span class="text-[9px] text-slate-400 text-center">สแกน Check-in</span>
                        </div>
                      </div>
                    </div>
                  </template>
                </div>

                <!-- ─── TAB: รีวิว ─────────────────────────────── -->
                <div v-show="activeTab === 'review'" class="p-5">

                  <!-- Already reviewed -->
                  <div v-if="alreadyReviewed" class="text-center py-10 space-y-3">
                    <div class="text-5xl">🌿</div>
                    <p class="font-bold text-forest text-lg">ขอบคุณสำหรับรีวิว!</p>
                    <p class="text-slate-500 text-sm">รีวิวของคุณส่งเรียบร้อยแล้ว<br>ทีมงานจะตรวจสอบก่อนนำขึ้นหน้าเว็บ</p>
                    <div v-if="reviewRating" class="text-2xl text-amber-400">
                      {{ '★'.repeat(reviewRating) }}{{ '☆'.repeat(5 - reviewRating) }}
                    </div>
                    <p v-if="reviewBody" class="text-sm text-slate-600 italic max-w-xs mx-auto">"{{ reviewBody }}"</p>
                  </div>

                  <!-- Review form -->
                  <div v-else class="space-y-5">
                    <div>
                      <p class="font-bold text-forest text-base">แบ่งปันประสบการณ์ 🌿</p>
                      <p class="text-sm text-slate-500 mt-0.5">{{ detail.packages?.tours?.title_th ?? detail.packages?.name }}</p>
                    </div>

                    <!-- Stars -->
                    <div>
                      <p class="text-xs font-bold text-slate-600 mb-2">คะแนนความพึงพอใจ *</p>
                      <div class="flex gap-1.5">
                        <button
                          v-for="i in 5" :key="i" type="button"
                          class="text-3xl transition-transform active:scale-90"
                          @click="reviewRating = i"
                        >
                          <span :class="i <= reviewRating ? 'text-amber-400' : 'text-slate-200'">★</span>
                        </button>
                      </div>
                      <p v-if="reviewRating" class="text-xs text-slate-400 mt-1">
                        {{ ['','แย่มาก','พอใช้','ดี','ดีมาก','ยอดเยี่ยม!'][reviewRating] }}
                      </p>
                    </div>

                    <!-- Name + Avatar -->
                    <div>
                      <label class="text-xs font-bold text-slate-600 block mb-1.5">ชื่อที่แสดง *</label>
                      <div class="flex items-center gap-3">
                        <img
                          v-if="avatarUrl"
                          :src="avatarUrl"
                          referrerpolicy="no-referrer"
                          class="w-10 h-10 rounded-full object-cover border border-slate-200 shrink-0"
                        />
                        <input
                          v-model="reviewName" type="text"
                          class="flex-1 border border-slate-200 rounded-xl px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-forest/30"
                          placeholder="เช่น มีน หรือ สมใจ จ."
                        />
                      </div>
                    </div>

                    <!-- Body -->
                    <div>
                      <label class="text-xs font-bold text-slate-600 block mb-1.5">รีวิว *</label>
                      <textarea
                        v-model="reviewBody" rows="4"
                        class="w-full border border-slate-200 rounded-xl px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-forest/30 resize-none"
                        placeholder="เล่าประสบการณ์ สิ่งที่ประทับใจ ไกด์ อาหาร วิว..."
                      />
                    </div>

                    <p v-if="reviewError" class="text-red-500 text-xs bg-red-50 rounded-xl px-4 py-2.5">{{ reviewError }}</p>

                    <button
                      class="w-full py-3 rounded-xl font-bold text-white text-sm transition-all flex items-center justify-center gap-2"
                      :class="reviewSaving ? 'bg-slate-300 cursor-not-allowed' : 'bg-forest hover:bg-forest/90 active:scale-95'"
                      :disabled="reviewSaving"
                      @click="submitReview"
                    >
                      <span v-if="reviewSaving" class="inline-block w-4 h-4 border-2 border-white/30 border-t-white rounded-full animate-spin" />
                      <Star v-else class="w-4 h-4" />
                      {{ reviewSaving ? 'กำลังส่ง...' : 'ส่งรีวิว' }}
                    </button>

                    <p class="text-xs text-slate-400 text-center">รีวิวจะแสดงหลังผ่านการตรวจสอบจากทีมงาน</p>
                  </div>

                </div>

              </div><!-- end scrollable -->

              <!-- Dialog footer -->
              <div v-if="detail.status === 'pending' || detail.status === 'confirmed'" class="px-5 py-4 border-t border-slate-100 shrink-0">
                <NuxtLink :to="`/payment/${detail.id}`"
                  class="block w-full text-center bg-primary hover:bg-leaf text-white font-bold py-3 rounded-xl transition text-sm">
                  {{ detail.status === 'pending' ? 'ชำระมัดจำ →' : 'ชำระยอดที่เหลือ →' }}
                </NuxtLink>
              </div>

            </template>
          </div>
        </div>
      </Transition>
    </Teleport>
  </div>
</template>

<script setup lang="ts">
import {
  User, UserCircle, CalendarDays, LogOut,
  MapPin, Package, Users, CreditCard, CheckCircle, AlertCircle,
  X, Check, XCircle, CheckCircle2, Ticket, QrCode,
  BusFront, ExternalLink, Clock, Star,
} from 'lucide-vue-next'
import { useSupabase } from '~/composables/useSupabase'

definePageMeta({ middleware: 'auth' })
useSeoMeta({ title: 'ประวัติการจอง — Marda Tour' })

const supabase    = useSupabase()
const DEFAULT_IMG = 'https://placehold.co/96x96/e2e8f0/94a3b8?text=Tour'
const displayName = ref('')
const userEmail   = ref('')
const avatarUrl   = ref('')

// Thai van seat layout (12 seats, right-hand drive — driver on right)
// seat_preference stored as seat number string e.g. "1", "5", "12"
interface VanRowDef { left: number[]; right: number[]; backFull?: number[] }
const VAN_LAYOUT: VanRowDef[] = [
  { left: [],       right: [1] },           // แถว 1: ที่นั่ง 1 ชิดขวา (หลังคนขับ)
  { left: [2,3,4],  right: [5,6] },         // แถว 2: 3 ซ้าย / 2 ขวา
  { left: [7],      right: [8,9] },         // แถว 3: 1 ซ้าย / 2 ขวา
  { left: [],       right: [], backFull: [10,11,12] }, // แถวหลัง: 3 เต็มแถว
]

const STATUS_MAP: Record<string, { label: string; cls: string }> = {
  pending:        { label: 'รอชำระมัดจำ',  cls: 'bg-amber-100 text-amber-700' },
  confirmed:      { label: 'ยืนยันแล้ว',    cls: 'bg-blue-100 text-blue-700' },
  partially_paid: { label: 'ชำระบางส่วน',  cls: 'bg-indigo-100 text-indigo-700' },
  fully_paid:     { label: 'ชำระครบแล้ว',  cls: 'bg-green-100 text-green-700' },
  cancelled:      { label: 'ยกเลิกแล้ว',   cls: 'bg-red-100 text-red-700' },
  completed:      { label: 'เสร็จสิ้น',     cls: 'bg-slate-100 text-slate-600' },
}
const PAY_STATUS: Record<string, { label: string; cls: string }> = {
  pending:       { label: 'รอสลิป',       cls: 'bg-amber-50 text-amber-600' },
  verifying:     { label: 'กำลังตรวจสอบ', cls: 'bg-blue-50 text-blue-600' },
  auto_approved: { label: 'อนุมัติแล้ว',   cls: 'bg-green-100 text-green-700' },
  success:       { label: 'สำเร็จ',        cls: 'bg-green-100 text-green-700' },
  rejected:      { label: 'ปฏิเสธ',       cls: 'bg-red-100 text-red-700' },
  expired:       { label: 'หมดอายุ',      cls: 'bg-slate-100 text-slate-500' },
}
const PAY_TYPE: Record<string, string> = { deposit: 'มัดจำ', remaining: 'ส่วนที่เหลือ', full: 'เต็มจำนวน' }
const PAY_METHOD: Record<string, string> = { promptpay_qr: 'PromptPay QR', bank_transfer: 'โอนธนาคาร' }
const FOOD_MAP: Record<string, string> = {
  vegetarian: 'มังสวิรัติ', vegan: 'วีแกน', halal: 'ฮาลาล', allergy: 'แพ้อาหาร', other: 'พิเศษอื่นๆ',
}

const THAI_MONTHS = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.']
function thaiDate(d: string) {
  if (!d) return '—'
  const dt = new Date(d)
  return `${dt.getDate()} ${THAI_MONTHS[dt.getMonth()]} ${dt.getFullYear() + 543 - 2500}`
}

// ─── Booking list ──────────────────────────────────────────────────────────────
const FILTERS = [
  { value: 'all', label: 'ทั้งหมด' }, { value: 'active', label: 'รอดำเนินการ' },
  { value: 'paid', label: 'ชำระแล้ว' }, { value: 'completed', label: 'เสร็จสิ้น' },
  { value: 'cancelled', label: 'ยกเลิก' },
]
const activeFilter = ref('all')

interface PaymentRow { id: string; payment_type: string; payment_method: string; amount: number; status: string }
interface BookingRow {
  id: string; booking_code: string; status: string; total_price: number
  num_adults: number; num_children: number; num_infants: number; created_at: string
  packages: { name: string; departure_date: string; return_date: string; tours: { title_th: string; location: string; cover_image_url: string | null } | null } | null
  payments: PaymentRow[]
}
const bookings = ref<BookingRow[]>([])
const loading  = ref(true)
const filtered = computed(() => {
  if (activeFilter.value === 'all') return bookings.value
  if (activeFilter.value === 'active') return bookings.value.filter(b => ['pending','confirmed','partially_paid'].includes(b.status))
  if (activeFilter.value === 'paid') return bookings.value.filter(b => b.status === 'fully_paid')
  if (activeFilter.value === 'completed') return bookings.value.filter(b => b.status === 'completed')
  if (activeFilter.value === 'cancelled') return bookings.value.filter(b => b.status === 'cancelled')
  return bookings.value
})

// ─── Dialog ────────────────────────────────────────────────────────────────────
const showDetail    = ref(false)
const detailLoading = ref(false)
const activeTab     = ref<'info' | 'seat' | 'ticket' | 'review'>('info')

const tabs = computed(() => {
  const base = [
    { id: 'info',   label: 'ข้อมูล',       icon: CalendarDays },
    { id: 'seat',   label: 'เลือกที่นั่ง',  icon: BusFront },
    { id: 'ticket', label: 'ตั๋ว / QR',    icon: Ticket },
  ]
  if (detail.value?.status === 'completed') {
    base.push({ id: 'review', label: 'รีวิว', icon: Star })
  }
  return base
})

interface TravelerRow {
  id: string; title: string; first_name_th: string; last_name_th: string
  first_name_en: string | null; last_name_en: string | null; age_type: string
  id_card_number: string | null; passport_number: string | null
  special_food: string | null; food_allergy_detail: string | null
  seat_preference: string | null; nickname: string | null
  qrDataUrl?: string
}
interface PickupPoint {
  name: string; address: string | null; pickup_time: string | null; map_url: string | null
}
interface DetailBooking {
  id: string; booking_code: string; status: string; total_price: number; package_id: string
  is_walk_in: boolean
  pickup_point: PickupPoint | null
  packages: { name: string; departure_date: string; return_date: string; inclusions: string[] | null; exclusions: string[] | null; tour_id: string | null; tours: { title_th: string } | null } | null
  payments: PaymentRow[]
  travelers: TravelerRow[]
}
interface SeatOccupant { travelerId: string; displayName: string; isMyBooking: boolean }

const detail          = ref<DetailBooking | null>(null)
const detailTravelers = ref<TravelerRow[]>([])
// seat_code → occupant info (from DB via SECURITY DEFINER function)
const packageSeatMap  = ref<Record<string, SeatOccupant>>({})

// Seat preference state
const selectedTravelerIdx  = ref(0)
// pendingPrefs: { traveler_id → seat_code } — changes not yet saved
const pendingPrefs = ref<Record<string, string>>({})
const savingSeats  = ref(false)
const seatError    = ref('')

// ─── Review state ──────────────────────────────────────────────────────────────
interface ReviewRow { id: string; name: string; body: string; rating: number | null; status: string }
const reviewRow     = ref<ReviewRow | null>(null)
const reviewRating  = ref(0)
const reviewName    = ref('')
const reviewBody    = ref('')
const reviewSaving  = ref(false)
const reviewDone    = ref(false)
const reviewError   = ref('')

const alreadyReviewed = computed(() => {
  if (reviewDone.value) return true
  if (!reviewRow.value) return false                           // ยังไม่มี row → แสดงฟอร์ม
  if (reviewRow.value.status !== 'pending') return true       // approved/rejected → ส่งแล้ว
  const hasContent = !!reviewRow.value.name?.trim() && !!reviewRow.value.body?.trim()
  return hasContent                                            // pending+มีข้อมูล → ส่งแล้ว รอตรวจ
})

async function submitReview() {
  if (!reviewName.value.trim()) { reviewError.value = 'กรุณากรอกชื่อ'; return }
  if (!reviewBody.value.trim()) { reviewError.value = 'กรุณาเขียนรีวิว'; return }
  if (reviewRating.value === 0) { reviewError.value = 'กรุณาให้คะแนน'; return }
  reviewError.value = ''
  reviewSaving.value = true
  try {
    const pkg = detail.value?.packages
    const tripName = pkg?.tours?.title_th || pkg?.name || ''
    const payload = {
      name:       reviewName.value.trim(),
      body:       reviewBody.value.trim(),
      rating:     reviewRating.value,
      status:     'pending',
      avatar_url: avatarUrl.value || null,
      trip_name:  tripName,
    }
    if (reviewRow.value) {
      const { error } = await supabase.from('reviews').update(payload).eq('id', reviewRow.value.id)
      if (error) throw error
    } else {
      const { error } = await supabase.from('reviews').insert({
        ...payload,
        booking_id: detail.value!.id,
        tour_id:    detail.value?.packages?.tour_id ?? null,
        source:     'customer',
        sort_order: 999,
        photo_urls: [],
      })
      if (error) throw error
    }
    reviewDone.value = true
  } catch (e: any) {
    reviewError.value = e.message ?? 'เกิดข้อผิดพลาด'
  } finally {
    reviewSaving.value = false
  }
}

const isDetailConfirmed = computed(() =>
  ['confirmed','partially_paid','fully_paid','completed'].includes(detail.value?.status ?? '')
)
const inclusions = computed(() => detail.value?.packages?.inclusions ?? [])
const exclusions = computed(() => detail.value?.packages?.exclusions ?? [])

const hasPendingPrefs = computed(() => Object.keys(pendingPrefs.value).length > 0)
const allPrefsSet = computed(() =>
  detailTravelers.value.length > 0 &&
  detailTravelers.value.every(t => t.seat_preference || pendingPrefs.value[t.id])
)

// Get current preference (pending takes priority over saved)
function getPrefFor(travelerId: string): string | null {
  return pendingPrefs.value[travelerId] ?? detailTravelers.value.find(t => t.id === travelerId)?.seat_preference ?? null
}

// Is a seat taken by someone OTHER than myTravelerId?
function isSeatTakenByOther(code: string, myTravelerId: string): boolean {
  // Check other travelers in my booking (pending prefs)
  for (const [tid, seat] of Object.entries(pendingPrefs.value)) {
    if (tid !== myTravelerId && seat === code) return true
  }
  // Check DB-saved seats from the whole package
  const occupant = packageSeatMap.value[code]
  if (occupant && occupant.travelerId !== myTravelerId) return true
  return false
}

// Returns true if the currently selected traveler has chosen this seat
function isMyCurrentSeat(code: string): boolean {
  const myTraveler = detailTravelers.value[selectedTravelerIdx.value]
  if (!myTraveler) return false
  return getPrefFor(myTraveler.id) === code
}

// Returns short display name for seat if occupied (null = available or my selection)
function getSeatOccupant(code: string): string | null {
  const myTraveler = detailTravelers.value[selectedTravelerIdx.value]
  // My currently selected traveler — show ✓ via isMyCurrentSeat
  if (myTraveler && getPrefFor(myTraveler.id) === code) return null

  // Another of my booking's travelers (pending pref)
  for (const [tid, seat] of Object.entries(pendingPrefs.value)) {
    if (seat === code) {
      const t = detailTravelers.value.find(t => t.id === tid)
      if (t) return (t.nickname || t.first_name_th).slice(0, 4)
    }
  }

  // DB-saved occupant (my booking or other booking)
  const occupant = packageSeatMap.value[code]
  if (occupant) return occupant.displayName.slice(0, 4)

  return null
}

// Whether a seat is occupied by someone from MY booking group (not me currently)
function isSeatMyGroup(code: string): boolean {
  const myTraveler = detailTravelers.value[selectedTravelerIdx.value]
  if (!myTraveler) return false
  // Another of my travelers (pending)
  for (const [tid, seat] of Object.entries(pendingPrefs.value)) {
    if (tid !== myTraveler.id && seat === code) return true
  }
  // DB saved — my booking, not my traveler
  const occupant = packageSeatMap.value[code]
  if (occupant && occupant.isMyBooking && occupant.travelerId !== myTraveler.id) return true
  return false
}

function prefSeatClass(code: string) {
  const myTraveler = detailTravelers.value[selectedTravelerIdx.value]
  if (!myTraveler) return 'bg-slate-100 border-slate-200 cursor-not-allowed'

  // My currently selected traveler's choice
  if (getPrefFor(myTraveler.id) === code) return 'bg-primary text-white border-primary shadow-sm scale-105'

  // Taken by another traveler from my booking group
  if (isSeatMyGroup(code)) return 'bg-blue-100 text-blue-700 border-blue-200 cursor-not-allowed'

  // Taken by another booking
  const occupant = packageSeatMap.value[code]
  if (occupant && !occupant.isMyBooking) return 'bg-slate-200 text-slate-500 border-slate-300 cursor-not-allowed'

  return 'bg-green-50 text-green-700 border-green-300 hover:bg-green-100 hover:border-green-400 hover:scale-105'
}

function selectPrefSeat(code: string) {
  const myTraveler = detailTravelers.value[selectedTravelerIdx.value]
  if (!myTraveler) return
  if (isSeatTakenByOther(code, myTraveler.id)) return

  // Toggle off if same seat clicked
  if (getPrefFor(myTraveler.id) === code) {
    const { [myTraveler.id]: _, ...rest } = pendingPrefs.value
    pendingPrefs.value = rest
  } else {
    pendingPrefs.value = { ...pendingPrefs.value, [myTraveler.id]: code }
    // Auto-advance to next without preference
    const nextIdx = detailTravelers.value.findIndex((t, i) => i > selectedTravelerIdx.value && !getPrefFor(t.id))
    if (nextIdx >= 0) selectedTravelerIdx.value = nextIdx
  }
}

async function savePreferences() {
  if (!Object.keys(pendingPrefs.value).length) return
  savingSeats.value = true; seatError.value = ''
  try {
    const updates = Object.entries(pendingPrefs.value)
    for (const [travelerId, seatCode] of updates) {
      const { error } = await supabase
        .from('travelers')
        .update({ seat_preference: seatCode })
        .eq('id', travelerId)
      if (error) throw error
      const t = detailTravelers.value.find(t => t.id === travelerId)
      if (t) t.seat_preference = seatCode
    }
    pendingPrefs.value = {}
    // Refresh package-wide seat map
    if (detail.value) {
      const { data: seatRows } = await supabase
        .rpc('get_package_seat_occupancy', { p_package_id: detail.value.package_id })
      if (seatRows) {
        const map: Record<string, SeatOccupant> = {}
        for (const row of seatRows as Array<{ seat_code: string; display_name: string; traveler_id: string; is_my_booking: boolean }>) {
          map[row.seat_code] = { travelerId: row.traveler_id, displayName: row.display_name, isMyBooking: row.is_my_booking }
        }
        packageSeatMap.value = map
      }
    }
  } catch (e: any) {
    seatError.value = e.message ?? 'บันทึกไม่สำเร็จ'
  } finally {
    savingSeats.value = false
  }
}

// ─── Open dialog ───────────────────────────────────────────────────────────────
async function openDetail(bookingId: string, initialTab: 'info' | 'seat' | 'ticket' | 'review' = 'info') {
  showDetail.value    = true
  detailLoading.value = true
  activeTab.value     = initialTab
  detail.value        = null
  detailTravelers.value = []
  pendingPrefs.value    = {}
  packageSeatMap.value  = {}
  selectedTravelerIdx.value = 0
  reviewRow.value = null; reviewRating.value = 0
  reviewName.value = displayName.value; reviewBody.value = ''
  reviewDone.value = false; reviewError.value = ''

  const { data } = await supabase
    .from('bookings')
    .select(`
      id, booking_code, status, total_price, package_id, is_walk_in,
      pickup_point:pickup_point_id(name, address, pickup_time, map_url),
      packages(name, departure_date, return_date, inclusions, exclusions, tour_id, tours(title_th)),
      payments(id, payment_type, payment_method, amount, status),
      travelers(id, title, first_name_th, last_name_th, first_name_en, last_name_en,
        age_type, id_card_number, passport_number, special_food, food_allergy_detail,
        seat_preference, nickname)
    `)
    .eq('id', bookingId)
    .single()

  detail.value = data as DetailBooking | null
  detailLoading.value = false
  if (!detail.value) return

  // Fetch review for completed bookings
  if (detail.value.status === 'completed') {
    const { data: rv } = await supabase
      .from('reviews')
      .select('id, name, body, rating, status')
      .eq('booking_id', bookingId)
      .maybeSingle()
    reviewRow.value = rv as ReviewRow | null
    if (rv) {
      reviewName.value   = rv.name?.trim() || displayName.value
      reviewBody.value   = rv.body ?? ''
      reviewRating.value = rv.rating ?? 0
    }
  }

  // Fetch seat occupancy for the whole package (SECURITY DEFINER bypasses RLS)
  const { data: seatRows } = await supabase
    .rpc('get_package_seat_occupancy', { p_package_id: detail.value.package_id })
  if (seatRows) {
    const map: Record<string, SeatOccupant> = {}
    for (const row of seatRows as Array<{ seat_code: string; display_name: string; traveler_id: string; is_my_booking: boolean }>) {
      map[row.seat_code] = {
        travelerId: row.traveler_id,
        displayName: row.display_name,
        isMyBooking: row.is_my_booking,
      }
    }
    packageSeatMap.value = map
  }

  const confirmed = isDetailConfirmed.value
  if (confirmed && detail.value.travelers?.length) {
    const QRCode = await import('qrcode').then(m => m.default ?? m)
    detailTravelers.value = await Promise.all(
      detail.value.travelers.map(async t => ({
        ...t,
        qrDataUrl: await QRCode.toDataURL(`MARDA:${detail.value!.booking_code}:${t.id}`, {
          width: 160, margin: 1, color: { dark: '#1B4332', light: '#ffffff' },
        }),
      }))
    )
  } else {
    detailTravelers.value = detail.value.travelers ?? []
  }
}

function closeDetail() { showDetail.value = false }

// ─── Fetch list ────────────────────────────────────────────────────────────────
onMounted(async () => {
  const { data: { session } } = await supabase.auth.getSession()
  if (!session) { loading.value = false; return }
  const meta = session.user.user_metadata
  displayName.value = meta?.full_name ?? meta?.name ?? ''
  userEmail.value   = session.user.email ?? ''
  avatarUrl.value   = meta?.avatar_url ?? ''
  const { data } = await supabase
    .from('bookings')
    .select(`id, booking_code, status, total_price, num_adults, num_children, num_infants, created_at,
      packages(name, departure_date, return_date, tours(title_th, location, cover_image_url)),
      payments(id, payment_type, payment_method, amount, status)`)
    .eq('user_id', session.user.id)
    .order('created_at', { ascending: false })
  bookings.value = (data as BookingRow[]) ?? []
  loading.value  = false
})

async function handleSignOut() {
  await supabase.auth.signOut()
  navigateTo('/auth/login')
}
</script>

<style scoped>
.dialog-enter-active, .dialog-leave-active { transition: opacity 0.2s ease; }
.dialog-enter-from, .dialog-leave-to { opacity: 0; }
.dialog-enter-from .relative { transform: translateY(40px); }
.dialog-leave-to .relative { transform: translateY(40px); }
</style>
