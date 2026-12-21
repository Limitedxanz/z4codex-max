Z4 CODEX – Clear Fields & Live A.Atk/A.Def Calculation

อัปเดต index.html ตามคำขอ:
1. เมื่อกด Clear All จะล้างไอเทมและตัวเลขโบนัสทุกช่องเป็นค่าว่าง/ศูนย์
2. ค่าพื้นฐาน Ability คงไว้เฉพาะ:
   - Hit/Grip/Team/Double/Special Atk = 510
   - Hit/Grip/Team/Double/Special Def = 510
   - Cri = 5.0, Cri Dmg = 50.0, HP = 7000, SP = 3500
3. โบนัส A.Atk/A.Def ที่กรอกในช่อง Normal Slot หรือ DE Slot คำนวณได้แม้ช่องนั้นยังไม่มีไอเทม
4. เมื่อพิมพ์ตัวเลข จะอัปเดตตาราง Ability ทันทีจาก input event โดยไม่ต้องกด Enter หรือคลิกออกจากช่อง
5. รองรับค่าติดลบ
6. เมื่อเลือกไอเทม โบนัสจากไอเทมและตัวเลขในช่องจะนำมารวมกับค่าพื้นฐาน

ไม่ต้องแก้ SQL หรือ Supabase; ใช้ไฟล์ index.html แทนไฟล์เดิมและ Deploy ใหม่
