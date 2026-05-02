<template>
  <section class="py-20 relative overflow-hidden">
    <div class="max-w-7xl mx-auto px-6">
      <div class="bg-earth rounded-[3rem] p-10 md:p-20 text-white flex flex-col md:flex-row items-center justify-between relative overflow-hidden">
        <div class="absolute top-0 right-0 p-8 opacity-10 pointer-events-none">
          <span class="material-symbols-outlined" style="font-size:150px">timer</span>
        </div>

        <div class="max-w-xl relative z-10">
          <span class="bg-white/20 px-4 py-1.5 rounded-full text-xs font-bold uppercase tracking-widest mb-6 inline-block">
            {{ $t('early_bird.tag') }}
          </span>
          <h2 class="text-4xl md:text-5xl font-extrabold mb-6 leading-tight">
            {{ $t('early_bird.title_line1') }}
            <br />
            {{ $t('early_bird.title_line2') }}
          </h2>
          <p class="text-lg opacity-90 mb-10 font-medium">{{ $t('early_bird.description') }}</p>
          <div class="flex items-center gap-6">
            <button class="bg-white text-earth px-10 py-4 rounded-2xl font-bold text-lg hover:bg-mist transition-all shadow-xl">
              {{ $t('early_bird.cta') }}
            </button>
            <p class="text-sm font-bold opacity-80 border-l-2 border-white/30 pl-6">
              {{ $t('early_bird.countdown_prefix') }}<br />{{ countdown }}
            </p>
          </div>
        </div>

        <div class="hidden lg:flex w-80 h-80 bg-white/10 rounded-full border border-white/20 items-center justify-center backdrop-blur-sm relative z-10 shrink-0">
          <span class="material-symbols-outlined" style="font-size:100px">landscape</span>
        </div>
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
const countdown = ref('18:15:30')

let interval: ReturnType<typeof setInterval>

onMounted(() => {
  let [h, m, s] = countdown.value.split(':').map(Number)
  interval = setInterval(() => {
    s--
    if (s < 0) { s = 59; m-- }
    if (m < 0) { m = 59; h-- }
    if (h < 0) { clearInterval(interval); return }
    countdown.value = `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`
  }, 1000)
})

onUnmounted(() => clearInterval(interval))
</script>
