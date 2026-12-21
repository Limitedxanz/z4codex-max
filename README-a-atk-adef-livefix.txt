Z4 CODEX – A.Atk / A.Def Live Calculation Fix

แก้ไข index.html เพื่อแก้ปัญหาค่า A.Atk และ A.Def จากช่องกรอกไม่อัปเดตในตารางคำนวณด้านล่าง

รายละเอียด:
- รวมค่า A.Atk จาก Normal Slot และ DE Slot แยกเป็นยอดรวม
- นำยอด A.Atk ไปบวกกับ Hit Atk, Grip Atk, Team Atk, Double Atk และ Special Atk
- รวมค่า A.Def จาก Normal Slot และ DE Slot แยกเป็นยอดรวม
- นำยอด A.Def ไปบวกกับ Hit Def, Grip Def, Team Def, Double Def และ Special Def
- รวมค่า A.Atk / A.Def ที่ติดมากับข้อมูลไอเทมด้วย
- รองรับค่าบวก ศูนย์ และค่าติดลบ
- รับการอัปเดตทั้ง input และ change event เพื่อให้ผลคำนวณเปลี่ยนตามช่องกรอกทันที

ตัวอย่าง:
หากรวม A.Atk จากทุกช่องได้ +50 จะเพิ่ม +50 ให้ ATK ทั้ง 5 ค่า
หากรวม A.Atk ได้ -20 จะลด 20 จาก ATK ทั้ง 5 ค่า
A.Def ทำงานในลักษณะเดียวกันกับ DEF ทั้ง 5 ค่า

ติดตั้ง:
นำ index.html ไปแทนไฟล์เดิมใน Vercel แล้ว Deploy ใหม่
ไม่ต้องรัน SQL และไม่ต้องเปลี่ยน Edge Function
