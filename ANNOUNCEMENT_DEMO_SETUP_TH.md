# Z4 CODEX – Announcement Bar Demo

## สิ่งที่เพิ่ม
- Announcement Bar ใต้ Navbar/Logo ในหน้า index และ feedback
- แถบโทนสีทอง/ดำให้เข้ากับธีม Z4 CODEX
- ข้อความวิ่งต่อเนื่อง หยุดเมื่อ hover และเคารพ prefers-reduced-motion
- Owner/Admin แก้ข้อความ เปิด/ปิด และเลือกความเร็วได้จากหน้า Admin Dashboard
- บันทึกลง Supabase จึงไม่ต้องแก้โค้ดหรือ Deploy ใหม่เมื่อเปลี่ยนประกาศ
- หน้าเว็บอ่านประกาศจาก Supabase และอัปเดตอัตโนมัติเมื่อมีการเปลี่ยนแปลง พร้อม fallback polling ทุก 60 วินาที

## เปิดใช้งาน Demo
1. Supabase > SQL Editor แล้วรัน `supabase/migrations/20261226_site_announcement.sql`
2. Deploy โปรเจกต์ ZIP นี้ขึ้น Vercel
3. Login หน้า Admin ด้วยบัญชี Owner/Admin
4. แก้ข้อความในกล่อง “จัดการ Announcement Bar” แล้วกด “บันทึกประกาศ”
5. เปิดหน้า Home และ Feedback เพื่อดูแถบประกาศใต้ Navbar

ค่าเริ่มต้นจะเปิดประกาศตัวอย่าง 1 ข้อความ สามารถแก้ไขหรือปิดได้ทันทีจากหน้า Admin

## ข้อจำกัดของการทดสอบ
ตรวจสอบ Syntax JavaScript และโครงสร้าง ZIP ได้ แต่ยังไม่ได้เชื่อมต่อ Supabase จริงหรือทดสอบบน Vercel ในสภาพแวดล้อมนี้
