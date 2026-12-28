# Fix: permission denied for table admin_roles

สาเหตุ: RLS policy ของ `simulation_bosses` และ Storage ไป query `public.admin_roles` โดยตรง
ทำให้การอ่านข้อมูลบอสจากหน้า Simulation/iframe ถูกปฏิเสธ แม้ผู้ใช้ทั่วไปควรอ่านบอสที่ active ได้

## วิธีแก้ (ต้องทำก่อน Deploy)
1. เปิด Supabase Dashboard → SQL Editor
2. เปิดไฟล์ `FIX_SIMULATION_ADMIN_ROLES_RLS.sql` ใน ZIP นี้
3. Run SQL ทั้งหมด
4. Refresh หน้าเว็บแบบ hard refresh (Ctrl+Shift+R)
5. เปิด Simulation ใหม่ และ Login Dashboard ใหม่

สคริปต์นี้ไม่ลบข้อมูลบอส ไม่สร้างตารางซ้ำ และไม่เปลี่ยนข้อมูล Skill Damage
มันปรับเฉพาะ RLS policies ให้ใช้ `public.z4_is_sim_admin()` ซึ่งเป็น SECURITY DEFINER function
ตรวจสอบ `admin_roles` อย่างปลอดภัยแทนการ query ตารางนั้นตรง ๆ ใน policy

หมายเหตุ: โค้ดและ SQL ตรวจสอบใน workspace แล้ว แต่ยังไม่สามารถรัน SQL กับ Supabase โปรเจกต์จริงแทนผู้ใช้ได้
