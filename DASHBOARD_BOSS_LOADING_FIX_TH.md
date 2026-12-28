# แก้ไขการโหลดข้อมูลบอสใน Login Dashboard

- แก้ `admin.html` ให้รีโหลด iframe ของ `boss-manager.html` หลังจากตรวจสอบ role Admin/Owner สำเร็จ
- ครอบคลุมทั้งกรณี Login ใหม่ และกรณีเปิดหน้าเว็บพร้อม session ที่ยังใช้งานได้
- สาเหตุเดิม: iframe ถูกโหลดตั้งแต่ก่อน Login จึงตรวจ session เป็นผู้ใช้ทั่วไป และไม่ได้ตรวจสิทธิ์ซ้ำเมื่อหน้าแม่ Login สำเร็จ
- ไม่เปลี่ยน schema ฐานข้อมูลหรือ SQL migration
- การจัดการบอสและการอ่านข้อมูลยังใช้ `simulation_bosses`, `simulation_settings` และ bucket `z4-boss-images` ตามเดิม

## ทดสอบหลัง Deploy
1. เปิดหน้า Login โดยยังไม่ Login แล้วเข้าสู่ระบบด้วยบัญชี Admin/Owner
2. ตรวจว่าแผง Simulation Database แสดงรายการบอสทันที โดยไม่ต้องเข้า Simulation แล้วกลับมา
3. เปลี่ยน Dropdown เลือกบอส ตรวจว่ารายละเอียดและค่าต่าง ๆ เปลี่ยนตามบอสที่เลือก
4. ทดสอบ Refresh หน้า Dashboard และตรวจว่าข้อมูลยังโหลดได้
