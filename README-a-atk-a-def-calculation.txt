Z4 CODEX – A.Atk / A.Def Calculation Update

แก้ไข index.html:
1. A.Atk จากข้อมูลไอเทมและช่อง A.Atk ในแต่ละ Slot ถูกนำไปบวกกับ Hit Atk,
   Grip Atk, Team Atk, Double Atk และ Special Atk
2. A.Def จากข้อมูลไอเทมและช่อง A.Def ในแต่ละ Slot ถูกนำไปบวกกับ Hit Def,
   Grip Def, Team Def, Double Def และ Special Def
3. รองรับค่าติดลบ โดยคำนวณตามเครื่องหมายจริง
4. แก้การแสดงค่า A.Atk / A.Def ในตารางรายการไอเทม ไม่ให้แสดง +-5

ตัวอย่าง:
ไอเทมมี Hit Atk 100, Grip Atk 50 และ A.Atk = -10
ผลคำนวณของ Hit Atk = 90 และ Grip Atk = 40

วิธีใช้งาน:
นำ index.html ในชุดนี้ไปแทนไฟล์เดิม แล้ว Deploy บน Vercel
ไม่ต้องแก้ไข SQL หรือ Supabase

หมายเหตุ:
การเปลี่ยนแปลงนี้แก้เฉพาะสูตรคำนวณในหน้า Equipment Builder และการแสดงค่า A.Atk/A.Def
ไม่เปลี่ยนโครงสร้างข้อมูลในฐานข้อมูล
