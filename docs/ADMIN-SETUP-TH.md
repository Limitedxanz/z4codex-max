# Z4 CODEX — Admin Dashboard และระบบอนุมัติไอเทม

## ไฟล์ที่เพิ่ม

- `admin.html` — หน้า Admin Dashboard (Supabase Auth)
- `supabase/migrations/20261221_admin_dashboard_item_approval.sql` — SQL สำหรับเพิ่ม Role, ตารางฐานข้อมูลไอเทม, RLS และ RPC อนุมัติ

## วิธีติดตั้ง

1. สำรองข้อมูล Supabase ก่อนเสมอ
2. เปิด Supabase Dashboard → SQL Editor → New Query
3. เปิดไฟล์ SQL ด้านบน คัดลอกทั้งหมดไปวาง แล้วกด Run
4. ไปที่ Authentication → Users แล้วสร้างผู้ใช้ Admin (Invite user หรือ Add user)
5. คัดลอก UUID ของผู้ใช้จากหน้า Authentication → Users
6. กลับ SQL Editor แล้วรันคำสั่งนี้ โดยแทน UUID ด้วยค่าจริง:

```sql
insert into public.admin_roles (user_id, role)
values ('ใส่-UUID-ของ-Admin-ตรงนี้', 'owner')
on conflict (user_id) do update set role = excluded.role;
```

7. Deploy โปรเจกต์ขึ้น Vercel ตามปกติ
8. เปิด `/admin.html` แล้วเข้าสู่ระบบด้วยอีเมลและรหัสผ่านที่สร้างไว้

## การทำงาน

- หน้า Admin อ่านข้อมูลจาก `feedback_submissions` ได้เฉพาะบัญชีที่มี Role
- รายการ Add New Item เริ่มต้นเป็น `pending`
- Admin เลือกกำลังตรวจสอบ / ขอแก้ไข / ไม่อนุมัติ / อนุมัติและเผยแพร่ได้
- เมื่ออนุมัติ ระบบ RPC จะสร้าง `items`, `item_stats` และ `item_images` แบบ atomic transaction
- Feedback สามารถทำเครื่องหมายว่าอ่านแล้ว หรือปิดรายการได้
- รูปภาพแสดงผ่าน signed URL โดยไม่ต้องเปิดสิทธิ์อ่าน submission ให้ผู้ใช้ทั่วไป
- การอนุมัติไม่ลบหรือแก้ Google Sheets เดิม

## ข้อจำกัดที่ต้องทราบ

ปัจจุบัน Equipment Builder ใน `index.html` ยังอ่านรายการไอเทมจาก Google Sheets อยู่ ดังนั้นรายการที่อนุมัติใน Admin จะถูกบันทึกเป็นข้อมูลกลางใน Supabase แต่ยังไม่ปรากฏในรายการเลือก Equipment Builder จนกว่าจะทำ Phase ถัดไปเพื่อย้าย/เชื่อมแหล่งข้อมูลหน้าเว็บให้ใช้ Supabase ด้วย

## ความปลอดภัย

- `SUPABASE_PUBLISHABLE_KEY` ในหน้าเว็บเป็น Publishable Key ที่ใช้กับ RLS ได้ ไม่ใช่ Secret/Service Role Key
- ห้ามใส่ Secret หรือ Service Role Key ใน HTML หรือ Git
- ห้ามเพิ่มผู้ใช้ทั่วไปลง `admin_roles`
- ควรเปิด MFA ให้บัญชีผู้ดูแล และใช้รหัสผ่านที่ไม่ซ้ำ
- ทดสอบ SQL บน Preview/โปรเจกต์สำรองก่อน Production หากทำได้

## Rollback

อย่าลบตารางหรือคอลัมน์หลังติดตั้งเพื่อ rollback ทันที เพราะข้อมูลที่อนุมัติอาจอ้างอิงตารางเหล่านี้อยู่ ให้ปิดลิงก์ Admin หรือเอา Role ออกจาก `admin_roles` ก่อน แล้วค่อยวางแผน migration ย้อนกลับโดยสำรองข้อมูลก่อน
