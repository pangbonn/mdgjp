-- ============================================================
-- Migration 016: Sample / Seed Data
-- Tour Booking System
--
-- ข้อมูลตัวอย่างสำหรับ dev/demo:
--   tours, packages, coupons, bank_accounts,
--   equipments, bookings, travelers, payments,
--   expenses, support_tickets, ticket_messages,
--   equipment_rentals
--
-- ⚠️  ต้องมี staff profile อยู่ในระบบก่อนรัน migration นี้
-- ============================================================

DO $$
DECLARE
  -- ── Profiles (ดึงจาก staff ที่มีอยู่) ───────────────────
  v_staff1   UUID;
  v_staff2   UUID;

  -- ── Tours ────────────────────────────────────────────────
  v_tour_samui     UUID;
  v_tour_chiangmai UUID;
  v_tour_phiphi    UUID;

  -- ── Packages ─────────────────────────────────────────────
  v_pkg_samui_std  UUID;
  v_pkg_samui_prem UUID;
  v_pkg_cm_std     UUID;
  v_pkg_cm_vip     UUID;
  v_pkg_pp_std     UUID;
  v_pkg_pp_prem    UUID;

  -- ── Coupons ──────────────────────────────────────────────
  v_coupon_summer  UUID;
  v_coupon_new     UUID;

  -- ── Equipment ────────────────────────────────────────────
  v_eq_mask        UUID;
  v_eq_fin         UUID;
  v_eq_lifejacket  UUID;
  v_eq_gopro       UUID;
  v_eq_drybox      UUID;

  -- ── Bookings ─────────────────────────────────────────────
  v_bk1 UUID;
  v_bk2 UUID;
  v_bk3 UUID;
  v_bk4 UUID;
  v_bk5 UUID;
  v_bk6 UUID;

  -- ── Payments ─────────────────────────────────────────────
  v_pay1 UUID;
  v_pay2 UUID;

  -- ── Tickets ──────────────────────────────────────────────
  v_ticket1 UUID;
  v_ticket2 UUID;
  v_ticket3 UUID;

BEGIN

  -- ── ดึง Staff profiles ──────────────────────────────────
  SELECT id INTO v_staff1 FROM profiles WHERE is_staff = true ORDER BY created_at LIMIT 1;
  SELECT id INTO v_staff2 FROM profiles WHERE is_staff = true ORDER BY created_at LIMIT 1 OFFSET 1;

  IF v_staff1 IS NULL THEN
    RAISE EXCEPTION 'ไม่พบ staff profile กรุณาสร้าง staff ก่อนรัน seed';
  END IF;
  IF v_staff2 IS NULL THEN
    v_staff2 := v_staff1;
  END IF;

  -- ============================================================
  -- BANK ACCOUNTS
  -- ============================================================
  INSERT INTO bank_accounts (bank_name, bank_code, account_number, account_name, promptpay_id, promptpay_type, is_primary, is_active)
  VALUES
    ('กสิกรไทย', 'KBANK', '087-3-45678-9', 'บริษัท มาร์ดา ทัวร์ จำกัด', '0812345678', 'phone', true, true),
    ('ไทยพาณิชย์', 'SCB',   '402-112233-4', 'บริษัท มาร์ดา ทัวร์ จำกัด', NULL, NULL, false, true)
  ON CONFLICT DO NOTHING;

  -- ============================================================
  -- COUPONS
  -- ============================================================
  INSERT INTO coupons (code, discount_type, discount_value, min_order_amount, max_uses, valid_from, valid_until, is_active)
  VALUES
    ('SUMMER25',   'percent', 15,     5000,  100, now(), now() + interval '6 months', true),
    ('NEWMEMBER',  'fixed',   500,    3000,  50,  now(), now() + interval '3 months', true),
    ('GROUPDEAL',  'percent', 10,    10000,  NULL, now(), now() + interval '1 year',  true),
    ('FLASH50',    'fixed',   50,     1000,  200, now(), now() + interval '7 days',   true)
  ON CONFLICT (code) DO NOTHING;

  SELECT id INTO v_coupon_summer FROM coupons WHERE code = 'SUMMER25';
  SELECT id INTO v_coupon_new    FROM coupons WHERE code = 'NEWMEMBER';

  -- ============================================================
  -- TOURS
  -- ============================================================

  -- Tour 1: เกาะสมุย
  INSERT INTO tours (title_th, title_en, description_th, description_en, highlights, location, duration_days, duration_nights, category, is_active)
  VALUES (
    'ดำน้ำตื้นเกาะสมุย 3 วัน 2 คืน',
    'Snorkeling Koh Samui 3D2N',
    'สัมผัสความงามใต้ท้องทะเลสุราษฎร์ธานี ดำน้ำชมปะการังหลากสี ปลาเขตร้อนกว่า 200 ชนิด '
    'พักผ่อนบนหาดทรายขาวที่เงียบสงบ พร้อมอาหารทะเลสดๆ จากชาวประมงท้องถิ่น',
    'Experience the beautiful underwater world of Koh Samui with colorful coral reefs and tropical fish.',
    'ดำน้ำ 3 จุดสวยงาม · อาหารทะเลสดมื้อกลางวัน · พักโรงแรม 4 ดาวริมหาด · รถรับ-ส่งสนามบิน',
    'เกาะสมุย', 3, 2, 'nature', true
  ) RETURNING id INTO v_tour_samui;

  -- Tour 2: เชียงใหม่
  INSERT INTO tours (title_th, title_en, description_th, description_en, highlights, location, duration_days, duration_nights, category, is_active)
  VALUES (
    'เที่ยวเชียงใหม่วัฒนธรรม 4 วัน 3 คืน',
    'Chiang Mai Culture 4D3N',
    'สัมผัสวัฒนธรรมล้านนาที่เชียงใหม่ เยี่ยมชมวัดโบราณกว่า 300 แห่ง ตลาดกาดหลวง '
    'นั่งรถสามล้อชมเมืองเก่า และเรียนทำอาหารเหนือแบบดั้งเดิม',
    'Discover the rich Lanna culture of Chiang Mai, ancient temples, local markets and traditional cuisine.',
    'ไหว้พระ 5 วัดสำคัญ · ตลาดถนนคนเดิน · เรียนทำอาหารเหนือ · ไร่ชาดอยแม่สลอง · พักบูทีครีสอร์ท',
    'เชียงใหม่', 4, 3, 'culture', true
  ) RETURNING id INTO v_tour_chiangmai;

  -- Tour 3: เกาะพีพี
  INSERT INTO tours (title_th, title_en, description_th, description_en, highlights, location, duration_days, duration_nights, category, is_active)
  VALUES (
    'ผจญภัยเกาะพีพี 2 วัน 1 คืน',
    'Phi Phi Adventure 2D1N',
    'ผจญภัยท่ามกลางหาดทรายขาวและน้ำทะเลใสในหมู่เกาะพีพี ดำน้ำชม Maya Bay '
    'โขดหินปูนตระหง่าน และเพลิดเพลินกับ Sunset ที่สวยงามระดับโลก',
    'Adventure in the stunning Phi Phi Islands, famous Maya Bay snorkeling and world-class sunsets.',
    'ดำน้ำ Maya Bay · ชมเกาะไก่ · Sunset Viewpoint · BBQ บาร์บีคิวริมหาด · ล่องเรือยอชต์',
    'กระบี่', 2, 1, 'adventure', true
  ) RETURNING id INTO v_tour_phiphi;

  -- ============================================================
  -- PACKAGES
  -- ============================================================

  -- Packages สมุย
  INSERT INTO packages (tour_id, name, departure_date, return_date, price_adult, price_child, price_infant,
                        total_seats, available_seats, status, inclusions, exclusions, hotel_info,
                        early_bird_discount, early_bird_deadline)
  VALUES (
    v_tour_samui,
    'สมุย Standard — มีนาคม 2026',
    '2026-03-15', '2026-03-17',
    6900, 4500, 0,
    20, 14, 'open',
    '["ตั๋วเครื่องบิน BKK-USM-BKK","โรงแรม 4 ดาว 2 คืน","อาหาร 3 มื้อ/วัน","อุปกรณ์ดำน้ำ","ไกด์ดำน้ำ","รถรับ-ส่งสนามบิน"]',
    '["ค่าใช้จ่ายส่วนตัว","ทิปไกด์และคนขับ","ประกันการเดินทาง"]',
    'Samui Horizon Resort 4★',
    10, '2026-02-28'
  ) RETURNING id INTO v_pkg_samui_std;

  INSERT INTO packages (tour_id, name, departure_date, return_date, price_adult, price_child, price_infant,
                        total_seats, available_seats, status, inclusions, exclusions, hotel_info)
  VALUES (
    v_tour_samui,
    'สมุย Premium — เมษายน 2026',
    '2026-04-10', '2026-04-12',
    9500, 6500, 0,
    16, 16, 'open',
    '["ตั๋วเครื่องบิน BKK-USM-BKK","วิลล่าส่วนตัวริมหาด 2 คืน","อาหาร All Inclusive","อุปกรณ์ดำน้ำ Premium","Underwater Camera","สปา 1 ครั้ง","รถ Private Transfer"]',
    '["ค่าใช้จ่ายส่วนตัว","ประกันการเดินทาง"]',
    'Anantara Samui Resort & Spa 5★'
  ) RETURNING id INTO v_pkg_samui_prem;

  -- Packages เชียงใหม่
  INSERT INTO packages (tour_id, name, departure_date, return_date, price_adult, price_child, price_infant,
                        total_seats, available_seats, status, inclusions, exclusions, hotel_info)
  VALUES (
    v_tour_chiangmai,
    'เชียงใหม่ Classic — มีนาคม 2026',
    '2026-03-20', '2026-03-23',
    7500, 5000, 0,
    24, 18, 'open',
    '["ตั๋วเครื่องบิน BKK-CNX-BKK","โรงแรม 3 ดาว 3 คืน","อาหาร 3 มื้อ/วัน","รถ + ไกด์ท้องถิ่น","เข้าชมวัดทุกแห่ง","เรียนทำอาหารเหนือ"]',
    '["ค่าใช้จ่ายส่วนตัว","ทิปไกด์","ช้อปปิ้งตลาดกลางคืน"]',
    'Nimman Mai Design Hotel 3★'
  ) RETURNING id INTO v_pkg_cm_std;

  INSERT INTO packages (tour_id, name, departure_date, return_date, price_adult, price_child, price_infant,
                        total_seats, available_seats, status, inclusions, exclusions, hotel_info,
                        early_bird_discount, early_bird_deadline)
  VALUES (
    v_tour_chiangmai,
    'เชียงใหม่ VIP — เมษายน 2026',
    '2026-04-18', '2026-04-21',
    12900, 8500, 0,
    12, 12, 'open',
    '["ตั๋วเครื่องบิน BKK-CNX-BKK (Business Class)","บูทีครีสอร์ท 4 ดาว 3 คืน","อาหาร 3 มื้อ/วัน","รถ Private + ไกด์ส่วนตัว","ล่องแพ Mae Taeng","ดอยอินทนนท์","Night Safari","สปา 2 ครั้ง"]',
    '["ค่าใช้จ่ายส่วนตัว","ทิปไกด์"]',
    'Rosewood Chiang Mai 5★',
    12, '2026-03-31'
  ) RETURNING id INTO v_pkg_cm_vip;

  -- Packages พีพี
  INSERT INTO packages (tour_id, name, departure_date, return_date, price_adult, price_child, price_infant,
                        total_seats, available_seats, status, inclusions, exclusions, hotel_info)
  VALUES (
    v_tour_phiphi,
    'พีพี Standard — กุมภาพันธ์ 2026',
    '2026-02-28', '2026-03-01',
    4900, 3200, 0,
    20, 8, 'open',
    '["เรือ Speed Boat จากกระบี่","พักรีสอร์ท 1 คืน","อาหาร 3 มื้อ","ดำน้ำ Maya Bay","BBQ Dinner ริมหาด"]',
    '["ตั๋วเครื่องบิน","ค่าใช้จ่ายส่วนตัว","ทิป"]',
    'Phi Phi Island Village Beach Resort 4★'
  ) RETURNING id INTO v_pkg_pp_std;

  INSERT INTO packages (tour_id, name, departure_date, return_date, price_adult, price_child, price_infant,
                        total_seats, available_seats, status, inclusions, exclusions, hotel_info)
  VALUES (
    v_tour_phiphi,
    'พีพี Premium — มีนาคม 2026',
    '2026-03-22', '2026-03-23',
    7200, 4800, 0,
    14, 14, 'open',
    '["เรือยอชต์ส่วนตัว","พัก Pool Villa 1 คืน","อาหาร All Inclusive","ดำน้ำ 4 จุด","Kayak","Sunset Cruise"]',
    '["ตั๋วเครื่องบิน","ค่าใช้จ่ายส่วนตัว"]',
    'Zeavola Resort & Spa 5★'
  ) RETURNING id INTO v_pkg_pp_prem;

  -- ============================================================
  -- EQUIPMENTS
  -- ============================================================
  INSERT INTO equipments (name_th, description, category, sku, stock_total, stock_available, deposit_amount, daily_rate, is_active)
  VALUES
    ('หน้ากากดำน้ำ',          'หน้ากากซิลิโคนนิ่ม Anti-fog รุ่น Pro',     'snorkel', 'EQ-SNK-001', 30, 26, 200,  50, true),
    ('ท่อหายใจ Snorkel',      'ท่อ Dry-top ป้องกันน้ำเข้าอัตโนมัติ',       'snorkel', 'EQ-SNK-002', 30, 27, 150,  30, true),
    ('ตีนกบ (คู่)',           'ตีนกบ Full-foot รุ่น Compact ปรับได้',       'snorkel', 'EQ-SNK-003', 25, 20, 300,  80, true),
    ('เสื้อชูชีพ',            'เสื้อชูชีพมาตรฐาน ISO 12402-5 ไซส์ S-XL',  'safety',  'EQ-SFT-001', 40, 38, 0,    0,  true),
    ('กล้อง GoPro Hero 12',   'กล้องกันน้ำ 4K พร้อม Selfie stick',          'photo',   'EQ-PHO-001', 8,  6,  1000, 300, true),
    ('กล่องกันน้ำ Dry Box',   'กล่องกันน้ำ IP68 ขนาด 5L สำหรับมือถือ',    'outdoor', 'EQ-OUT-001', 15, 14, 200,  50, true)
  ON CONFLICT (sku) DO NOTHING;

  SELECT id INTO v_eq_mask       FROM equipments WHERE sku = 'EQ-SNK-001';
  SELECT id INTO v_eq_fin        FROM equipments WHERE sku = 'EQ-SNK-003';
  SELECT id INTO v_eq_lifejacket FROM equipments WHERE sku = 'EQ-SFT-001';
  SELECT id INTO v_eq_gopro      FROM equipments WHERE sku = 'EQ-PHO-001';
  SELECT id INTO v_eq_drybox     FROM equipments WHERE sku = 'EQ-OUT-001';

  -- ============================================================
  -- BOOKINGS
  -- ============================================================

  -- Booking 1: fully_paid (สมุย Standard)
  INSERT INTO bookings (
    user_id, package_id, created_by,
    num_adults, num_children, num_infants,
    package_price, total_price,
    status, notes
  ) VALUES (
    v_staff1, v_pkg_samui_std, v_staff2,
    2, 1, 0,
    6900*2 + 4500*1, 6900*2 + 4500*1,
    'fully_paid',
    'ขอห้องพักวิวทะเล'
  ) RETURNING id INTO v_bk1;

  -- Booking 2: confirmed + coupon (เชียงใหม่ Classic)
  INSERT INTO bookings (
    user_id, package_id, coupon_id, created_by,
    num_adults, num_children, num_infants,
    package_price, discount_amount, total_price,
    status
  ) VALUES (
    v_staff2, v_pkg_cm_std, v_coupon_new, v_staff1,
    2, 0, 0,
    7500*2, 500, 7500*2 - 500,
    'confirmed'
  ) RETURNING id INTO v_bk2;

  -- Booking 3: pending (พีพี Standard)
  INSERT INTO bookings (
    user_id, package_id,
    num_adults, num_children, num_infants,
    package_price, total_price,
    status, notes
  ) VALUES (
    v_staff1, v_pkg_pp_std,
    3, 0, 0,
    4900*3, 4900*3,
    'pending',
    'กลุ่มเพื่อน 3 คน'
  ) RETURNING id INTO v_bk3;

  -- Booking 4: partially_paid (สมุย Premium)
  INSERT INTO bookings (
    user_id, package_id, coupon_id,
    num_adults, num_children, num_infants,
    package_price, discount_amount, total_price,
    status
  ) VALUES (
    v_staff2, v_pkg_samui_prem, v_coupon_summer,
    2, 0, 0,
    9500*2, 9500*2*0.15, 9500*2 - 9500*2*0.15,
    'partially_paid'
  ) RETURNING id INTO v_bk4;

  -- Booking 5: cancelled (เชียงใหม่ VIP)
  INSERT INTO bookings (
    user_id, package_id, created_by,
    num_adults, num_children, num_infants,
    package_price, total_price,
    status, cancel_reason
  ) VALUES (
    v_staff1, v_pkg_cm_vip, v_staff2,
    1, 0, 0,
    12900, 12900,
    'cancelled',
    'ลูกค้าเปลี่ยนแผนการเดินทาง'
  ) RETURNING id INTO v_bk5;

  -- Booking 6: fully_paid (พีพี Premium)
  INSERT INTO bookings (
    user_id, package_id,
    num_adults, num_children, num_infants,
    package_price, total_price,
    status, internal_notes
  ) VALUES (
    v_staff2, v_pkg_pp_prem,
    2, 1, 0,
    7200*2 + 4800*1, 7200*2 + 4800*1,
    'fully_paid',
    'VIP customer — จัดดอกไม้ต้อนรับในห้อง'
  ) RETURNING id INTO v_bk6;

  -- ============================================================
  -- TRAVELERS
  -- ============================================================

  -- Travelers for BK1 (2A 1C)
  INSERT INTO travelers (booking_id, title, first_name_th, last_name_th, first_name_en, last_name_en, gender, date_of_birth, age_type, id_card_number, nationality, phone, special_food, emergency_contact_name, emergency_contact_phone)
  VALUES
    (v_bk1, 'นาย',     'สมชาย',  'ใจดี',    'Somchai',  'Jaidee',    'male',   '1985-06-15', 'adult',  '1100200300412', 'Thai', '0812345678', 'none',    'นางสมหมาย ใจดี', '0891234567'),
    (v_bk1, 'นางสาว', 'วาสนา',  'ใจดี',    'Wassana',  'Jaidee',    'female', '1990-03-22', 'adult',  '1100200300456', 'Thai', '0823456789', 'halal',   'นางสมหมาย ใจดี', '0891234567'),
    (v_bk1, 'เด็กหญิง','มินตรา', 'ใจดี',   'Mintra',   'Jaidee',    'female', '2018-09-10', 'child',  NULL,            'Thai', NULL,         'none',    'นางสมหมาย ใจดี', '0891234567');

  -- Travelers for BK2 (2A)
  INSERT INTO travelers (booking_id, title, first_name_th, last_name_th, first_name_en, last_name_en, gender, date_of_birth, age_type, passport_number, nationality, phone, special_food, emergency_contact_name, emergency_contact_phone)
  VALUES
    (v_bk2, 'นาย',    'ธนพล',  'รักไทย',  'Thanapon', 'Rakthai',   'male',   '1982-11-08', 'adult', 'AA1234567', 'Thai', '0834567890', 'vegetarian', 'นางสุดา รักไทย',   '0867654321'),
    (v_bk2, 'นาง',    'สุดา',  'รักไทย',  'Suda',     'Rakthai',   'female', '1984-07-25', 'adult', 'AA7654321', 'Thai', '0845678901', 'vegetarian', 'นายธนพล รักไทย',   '0834567890');

  -- Travelers for BK3 (3A)
  INSERT INTO travelers (booking_id, title, first_name_th, last_name_th, first_name_en, last_name_en, gender, date_of_birth, age_type, id_card_number, nationality, phone, emergency_contact_name, emergency_contact_phone)
  VALUES
    (v_bk3, 'นาย',    'กิตติ',  'มีสุข',   'Kitti',    'Meesuk',    'male',   '1995-02-14', 'adult', '1200300400512', 'Thai', '0856789012', 'แม่กิตติ',    '0212345678'),
    (v_bk3, 'นาย',    'ปรีชา',  'สว่างใจ', 'Preecha',  'Sawangjai', 'male',   '1994-08-30', 'adult', '1200300400612', 'Thai', '0867890123', 'แม่ปรีชา',    '0223456789'),
    (v_bk3, 'นางสาว','อรนุช',  'สดใส',    'Oranut',   'Sodsai',    'female', '1996-12-05', 'adult', '1200300400712', 'Thai', '0878901234', 'แม่อรนุช',    '0234567890');

  -- Travelers for BK4 (2A)
  INSERT INTO travelers (booking_id, title, first_name_th, last_name_th, first_name_en, last_name_en, gender, date_of_birth, age_type, passport_number, nationality, phone, special_food, food_allergy_detail, emergency_contact_name, emergency_contact_phone)
  VALUES
    (v_bk4, 'Mr.',    'James',  'Wilson',  'James',    'Wilson',    'male',   '1978-04-20', 'adult', 'US8765432', 'American', '+12125551234', 'allergy',  'nut allergy — no peanuts', 'Sarah Wilson',   '+12125555678'),
    (v_bk4, 'Ms.',    'Emily',  'Wilson',  'Emily',    'Wilson',    'female', '1980-09-15', 'adult', 'US8765433', 'American', '+12125551235', 'none',     NULL,                       'Sarah Wilson',   '+12125555678');

  -- Travelers for BK6 (2A 1C)
  INSERT INTO travelers (booking_id, title, first_name_th, last_name_th, first_name_en, last_name_en, gender, date_of_birth, age_type, passport_number, nationality, phone, special_food, emergency_contact_name, emergency_contact_phone)
  VALUES
    (v_bk6, 'นาย',    'วิชัย',  'เจริญ',   'Wichai',   'Charoen',   'male',   '1975-01-30', 'adult', 'TH9988776', 'Thai',  '0889012345', 'none',    'นางมาลี เจริญ',  '0212345000'),
    (v_bk6, 'นาง',    'มาลี',   'เจริญ',   'Mali',     'Charoen',   'female', '1977-05-18', 'adult', 'TH9988775', 'Thai',  '0890123456', 'halal',   'นายวิชัย เจริญ', '0889012345'),
    (v_bk6, 'เด็กชาย','ภูผา',  'เจริญ',   'Phupa',    'Charoen',   'male',   '2015-11-22', 'child', NULL,        'Thai',  NULL,         'none',    'นางมาลี เจริญ',  '0890123456');

  -- ============================================================
  -- PAYMENTS
  -- ============================================================

  -- Payment BK1 — full (success)
  INSERT INTO payments (booking_id, amount, payment_type, payment_method, status, sender_name, sender_bank, verified_by, verified_at)
  VALUES (v_bk1, 6900*2 + 4500*1, 'full', 'bank_transfer', 'success', 'สมชาย ใจดี', 'KBANK', v_staff2, now() - interval '5 days')
  RETURNING id INTO v_pay1;

  -- Payment BK2 — deposit (success)
  INSERT INTO payments (booking_id, amount, payment_type, payment_method, status, sender_name, sender_bank, verified_by, verified_at)
  VALUES (v_bk2, 3000, 'deposit', 'promptpay_qr', 'success', 'ธนพล รักไทย', 'SCB', v_staff1, now() - interval '2 days')
  RETURNING id INTO v_pay2;

  -- Payment BK4 — deposit (success) แต่ยังจ่ายไม่ครบ
  INSERT INTO payments (booking_id, amount, payment_type, payment_method, status, sender_name, sender_bank, verified_by, verified_at)
  VALUES (v_bk4, 5000, 'deposit', 'bank_transfer', 'success', 'James Wilson', 'BBL', v_staff1, now() - interval '1 day');

  -- Payment BK3 — pending (รอลูกค้าอัปสลิป)
  INSERT INTO payments (booking_id, amount, payment_type, payment_method, status)
  VALUES (v_bk3, 4900*3, 'full', 'promptpay_qr', 'pending');

  -- Payment BK6 — full (success)
  INSERT INTO payments (booking_id, amount, payment_type, payment_method, status, sender_name, sender_bank, verified_by, verified_at)
  VALUES (v_bk6, 7200*2 + 4800*1, 'full', 'bank_transfer', 'success', 'วิชัย เจริญ', 'KBANK', v_staff2, now() - interval '10 days');

  -- ============================================================
  -- EQUIPMENT RENTALS
  -- ============================================================

  INSERT INTO equipment_rentals (booking_id, equipment_id, quantity, deposit_amount, status, handed_over_at, handed_over_by, handover_notes)
  VALUES
    -- BK1 เช่าหน้ากาก + ตีนกบ → handed_over แล้ว
    (v_bk1, v_eq_mask, 2, 200*2, 'handed_over', now() - interval '2 days', v_staff2, 'ตรวจสอบอุปกรณ์สมบูรณ์ก่อนส่ง'),
    (v_bk1, v_eq_fin,  2, 300*2, 'handed_over', now() - interval '2 days', v_staff2, NULL),
    -- BK2 เช่า GoPro → pending รอส่งมอบ
    (v_bk2, v_eq_gopro, 1, 1000, 'pending', NULL, NULL, NULL),
    -- BK6 เช่าหลายรายการ → returned
    (v_bk6, v_eq_mask,        3, 200*3, 'returned',   now() - interval '8 days', v_staff1, NULL),
    (v_bk6, v_eq_lifejacket,  3, 0,     'returned',   now() - interval '8 days', v_staff1, NULL),
    (v_bk6, v_eq_gopro,       1, 1000,  'returned',   now() - interval '8 days', v_staff1, NULL)
  ON CONFLICT (booking_id, equipment_id) DO NOTHING;

  -- ============================================================
  -- EXPENSES
  -- ============================================================

  INSERT INTO expenses (title, category, amount, paid_method, description, expense_date, status, submitted_by)
  VALUES
    ('ค่าน้ำมันรถรับ-ส่งนักท่องเที่ยว สนามบินสมุย',   'transport',     850,  'cash',          'รอบมีนาคม บก. SMZ-001',          CURRENT_DATE - 3,  'approved', v_staff1),
    ('ค่าอาหารกลางวันทีม 5 คน (ประชุมแพ็คเกจใหม่)',   'food',          620,  'cash',          'ประชุมวางแผน Q2',                 CURRENT_DATE - 7,  'approved', v_staff2),
    ('ค่าซื้อถ่านกล้อง GoPro (10 ก้อน)',              'equipment',     350,  'company_card',  'EQ-PHO-001 สำรองถ่าน',            CURRENT_DATE - 1,  'pending',  v_staff1),
    ('ค่าโฆษณา Facebook Ads — Package สมุย April',   'marketing',    2500,  'credit_card',   'Budget boost มีนาคม-เมษายน',      CURRENT_DATE - 5,  'pending',  v_staff2),
    ('ค่าที่พักไกด์ (เชียงใหม่ classic รอบ 20 มี.ค.)', 'accommodation', 900, 'bank_transfer', '1 คืน ใกล้จุดนัดพบลูกค้า',       CURRENT_DATE - 2,  'pending',  v_staff1);

  -- ============================================================
  -- SUPPORT TICKETS
  -- ============================================================

  INSERT INTO support_tickets (customer_id, booking_id, channel, subject, status, priority, assigned_to)
  VALUES (v_staff1, v_bk3, 'line', 'สอบถามสถานะการชำระเงิน', 'open', 'medium', v_staff2)
  RETURNING id INTO v_ticket1;

  INSERT INTO support_tickets (customer_id, booking_id, channel, subject, status, priority, assigned_to)
  VALUES (v_staff2, v_bk4, 'email', 'ขอเปลี่ยนแปลงวันเดินทาง', 'in_progress', 'high', v_staff1)
  RETURNING id INTO v_ticket2;

  INSERT INTO support_tickets (customer_id, booking_id, channel, subject, status, priority, assigned_to)
  VALUES (v_staff1, NULL, 'phone', 'สอบถามข้อมูลทัวร์เกาะพีพี', 'resolved', 'low', NULL)
  RETURNING id INTO v_ticket3;

  -- ── Ticket Messages ────────────────────────────────────────

  -- Ticket 1: สอบถามสถานะชำระเงิน
  INSERT INTO ticket_messages (ticket_id, sender_id, body, is_internal)
  VALUES
    (v_ticket1, v_staff1, 'สวัสดีครับ ผมจองทัวร์พีพีไป แต่ยังไม่ได้รับการยืนยันการชำระเงินเลยครับ รอนานมากแล้ว', false),
    (v_ticket1, v_staff2, 'สวัสดีครับ ขอโทษที่ทำให้รอนะครับ ตรวจสอบให้เลย', false),
    (v_ticket1, v_staff2, 'ตรวจแล้วพบว่า payment ยังอยู่ใน pending รอลูกค้าอัปสลิปเงินโอนครับ', true);

  -- Ticket 2: ขอเปลี่ยนวันเดินทาง
  INSERT INTO ticket_messages (ticket_id, sender_id, body, is_internal)
  VALUES
    (v_ticket2, v_staff2, 'สวัสดีค่ะ อยากสอบถามเรื่องการเปลี่ยนวันเดินทางทัวร์เชียงใหม่ค่ะ จากวันที่ 20 มี.ค. เป็น 27 มี.ค. ได้ไหมคะ', false),
    (v_ticket2, v_staff1, 'สวัสดีครับ ขอเช็คกับฝ่าย Sales ก่อนนะครับ จะรีบแจ้งกลับให้ทราบ', false),
    (v_ticket2, v_staff1, 'เช็คแล้ว รอบ 27 มี.ค. ยังมีที่ว่าง 6 ที่นั่ง — ลูกค้าต้องการย้ายได้เลย แต่ต้องตรวจเรื่อง coupon ว่าใช้ได้อยู่ไหม', true),
    (v_ticket2, v_staff1, 'ยินดีแจ้งว่าสามารถย้ายได้เลยครับ ไม่มีค่าธรรมเนียม จะดำเนินการให้ทันทีค่ะ', false);

  -- Ticket 3: สอบถามทั่วไป
  INSERT INTO ticket_messages (ticket_id, sender_id, body, is_internal)
  VALUES
    (v_ticket3, v_staff1, 'ทัวร์พีพี 2 วัน 1 คืน เหมาะกับเด็กอายุ 5 ขวบไหมครับ มีกิจกรรมอะไรบ้าง', false),
    (v_ticket3, v_staff2, 'สวัสดีครับ เหมาะสมมากครับ กิจกรรมหลักคือดำน้ำตื้น Maya Bay, ล่องเรือยอชต์ และ BBQ ริมหาดตอนค่ำครับ สำหรับเด็กเล็กมีเสื้อชูชีพและไกด์ดูแลตลอดครับ', false);

  RAISE NOTICE '✅ Seed data inserted successfully.';
  RAISE NOTICE '   Tours: 3 | Packages: 6 | Coupons: 4 | Equipment: 6';
  RAISE NOTICE '   Bookings: 6 | Travelers: 16 | Payments: 5';
  RAISE NOTICE '   Expenses: 5 | Support Tickets: 3 | Rentals: 6';

END $$;
