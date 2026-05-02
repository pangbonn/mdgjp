import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

export interface PackageInterest {
  id: string
  package_id: string
  user_id: string | null
  name: string
  phone: string | null
  email: string | null
  notes: string | null
  created_at: string
}

export type InterestInsert = {
  package_id: string
  name: string
  phone?: string | null
  email?: string | null
  notes?: string | null
  user_id?: string | null
}

export const useInterestStore = defineStore('interests', () => {
  const interests  = ref<PackageInterest[]>([])
  const loading    = ref(false)

  // จำนวนคนสนใจแต่ละ package (cache สำหรับ PackageListPage)
  const countByPackage = ref<Record<string, number>>({})

  const total = computed(() => interests.value.length)

  async function fetchInterests(packageId: string) {
    loading.value = true
    try {
      const { data, error } = await supabase
        .from('package_interests')
        .select('*')
        .eq('package_id', packageId)
        .order('created_at', { ascending: true })
      if (error) throw error
      interests.value = data ?? []
    } finally {
      loading.value = false
    }
  }

  // ดึงจำนวนคนสนใจสำหรับ package หลาย ๆ อัน (ใช้ใน list page)
  async function fetchCountByPackages(packageIds: string[]) {
    if (packageIds.length === 0) return
    const { data, error } = await supabase
      .from('package_interests')
      .select('package_id')
      .in('package_id', packageIds)
    if (error) return
    const map: Record<string, number> = {}
    for (const row of data ?? []) {
      map[row.package_id] = (map[row.package_id] ?? 0) + 1
    }
    countByPackage.value = { ...countByPackage.value, ...map }
  }

  async function addInterest(payload: InterestInsert) {
    const { data, error } = await supabase
      .from('package_interests')
      .insert(payload)
      .select()
      .single()
    if (error) throw error
    if (data) {
      interests.value.push(data)
      countByPackage.value[payload.package_id] = (countByPackage.value[payload.package_id] ?? 0) + 1
    }
    return data
  }

  async function removeInterest(id: string, packageId: string) {
    const { error } = await supabase
      .from('package_interests')
      .delete()
      .eq('id', id)
    if (error) throw error
    interests.value = interests.value.filter(i => i.id !== id)
    const cur = countByPackage.value[packageId] ?? 0
    if (cur > 0) countByPackage.value[packageId] = cur - 1
  }

  return {
    interests, loading, total, countByPackage,
    fetchInterests, fetchCountByPackages, addInterest, removeInterest,
  }
})
