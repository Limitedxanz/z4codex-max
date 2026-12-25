# Z4 Codex – Dashboard Delete Permission

## สิ่งที่เพิ่ม
- Owner และ Admin จะเห็นปุ่ม “ลบข้อมูลถาวร” ในรายการ “อนุมัติแล้ว”
- Owner และ Admin จะเห็นปุ่มเดียวกันในรายการ “Feedback ที่อ่านแล้ว”
- Editor / Reviewer จะไม่เห็นปุ่ม และ RPC ปฏิเสธการลบจากฝั่งฐานข้อมูลด้วย
- เมื่อลบรายการไอเทมที่อนุมัติแล้ว จะลบ Published Item ที่เชื่อมโยงและข้อมูลลูกค้าในฐานข้อมูลด้วย
- ระบบส่งคืน Storage paths ให้หน้า Admin ลบรูปภาพที่เกี่ยวข้องใน bucket `new-item-images`

## ขั้นตอนก่อน Deploy
1. เปิด Supabase Dashboard > SQL Editor
2. รันไฟล์ `supabase/migrations/20261226_admin_delete_dashboard_records.sql`
3. ตรวจสอบว่า Owner/Admin มี role ใน `public.admin_roles` ถูกต้อง
4. Deploy โปรเจกต์นี้ขึ้น Vercel

## ข้อควรทราบ
- การลบเป็นการลบถาวรและไม่สามารถย้อนกลับได้
- ถ้าลบแถวฐานข้อมูลสำเร็จแต่ Storage ลบไม่สำเร็จ หน้า Admin จะแจ้งเตือนให้ทราบ อาจต้องลบไฟล์ค้างใน Storage ด้วยตนเอง
- ตรวจสอบการทำงานจริงกับ Supabase Preview/Production ก่อนใช้งานจริง
