# Z4 CODEX Navigation & Boss Manage Update

## Changes
- แยกส่วนจัดการบอสและ Skill Damage ออกจาก Login Dashboard เป็นหน้า `boss-manage.html`
- เพิ่มเมนู `Boss Manage` สำหรับ role `admin` และ `owner` เท่านั้น
- คืนเมนู `Item Manage` และ `Bonus Set` สำหรับ role `admin` และ `owner`
- ลำดับเมนู User ทั่วไป: Home > Simulation > Feedback > Login
- ลำดับเมนู Admin/Owner: Home > Simulation > Feedback > Item Manage > Bonus Set > Boss Manage > Login
- ลบกรอบ iframe จัดการบอสออกจาก Dashboard
- เพิ่ม `assets/js/role-nav.js` เพื่อแสดง/ซ่อนเมนูตาม role ในทุกหน้า

## Access control
- เมนู Admin/Owner ตรวจสอบจาก `admin_roles.role` ด้วย `user_id` ของ Supabase session
- หน้า Boss Manage ยังคงตรวจสอบ role ซ้ำภายในหน้า และการบันทึก/แก้ไข/ลบข้อมูลยังจำกัด Admin/Owner
- การซ่อนเมนูเป็นเพียง UI; ควรคง RLS/SQL policies ใน Supabase สำหรับความปลอดภัยของข้อมูล

## Verification
- ตรวจ JavaScript inline scripts ด้วย `node --check` แล้ว ไม่พบ syntax errors
- ยังไม่ได้ทดสอบการ Login กับ Supabase production จริง
