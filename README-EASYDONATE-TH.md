# Z4 CODEX — Vercel + EasyDonate API

โปรเจกต์นี้เป็น Static HTML และมี Vercel Serverless Function เพิ่มใน `api/easydonate.js`

## Environment Variable

ตั้งค่าใน Vercel → Project → Settings → Environment Variables

- Name: `EASYDONATE_API_KEY`
- Type: Secret
- Environment: Production (และ Preview หากต้องการทดสอบ Preview)

ห้ามใส่ API Key ลงใน `index.html`, JavaScript ฝั่ง browser หรือ Git repository

## API route

หลัง Deploy แล้ว ทดสอบได้ที่:

`https://<your-domain>/api/easydonate?page=1`

Route นี้จะส่งคำขอจาก Server ไปยัง EasyDonate:

`GET https://api.easydonate.app/api/v1/donations?page=1`

โดยแนบ `Authorization: Bearer <EASYDONATE_API_KEY>` ฝั่ง Server เท่านั้น

## Error ที่อาจพบ

- `500`: ยังไม่ได้ตั้ง `EASYDONATE_API_KEY` ใน Environment ของ Deployment นี้
- `401`: EasyDonate ไม่ยอมรับ API Key
- `403`: API Key ยังไม่มี scope `read:donations` หรือบัญชียังไม่ได้รับสิทธิ์ API Closed Alpha
- `429`: เกิน Rate Limit ของ EasyDonate

หลังแก้ Environment Variables ต้อง Redeploy เพื่อให้ Function ใช้ค่าใหม่

## หมายเหตุ

Leaderboard iframe เดิมยังคงอยู่ในหน้าเว็บและไม่ได้ถูกเปลี่ยนแปลง การแสดงข้อมูลจาก API โดยตรงจะต้องตรวจสอบโครงสร้าง JSON ที่บัญชี EasyDonate ส่งกลับมาก่อน เพื่อ map ชื่อผู้โดเนท ยอดรวม และช่วงเวลาจัดอันดับให้ถูกต้อง


## Leaderboard ในหน้าเว็บไซต์

หน้า `index.html` เรียก `/api/easydonate?page=N` ผ่าน same-origin Vercel Function
แล้วรวมยอด `amount` ของรายการที่มี `status: SUCCESS` แยกตาม `donatorName`
เรียงตามยอดรวมและแสดง 4 อันดับแรก อัปเดตทุก 60 วินาที

หมายเหตุ: API response ที่ทดสอบได้มี `data.histories`, `totalPage`, `donatorName`,
`amount` และ `status` จึงใช้ฟิลด์เหล่านี้ในการจัดอันดับ หาก EasyDonate เปลี่ยน schema
หรือมีรายการมากกว่า 20 หน้า ต้องปรับ pagination เพิ่มเติม


## ช่อง Nickname (Title Database)

- ช่องสุดท้ายของแถวอุปกรณ์เปิดใช้งานเป็นช่อง `Nickname`
- ใช้ไอคอนเริ่มต้นจาก `img/nickname.png`
- ดึงรายการจากแท็บ Google Sheets ชื่อ `title` (ตัวพิมพ์เล็ก)
- ตัวอ่านข้อมูลอิงชื่อหัวคอลัมน์จาก Google Sheets จึงรองรับทั้ง `name` และ `title`
- รองรับ `image_url`, `ability` และค่าสเตตัสตามชื่อคอลัมน์ในฐานข้อมูล
- เมื่อเลือก Nickname แล้ว รูปจาก `image_url` จะแสดงแทนไอคอน และค่าสเตตัสจะถูกรวมด้วยระบบคำนวณเดิม


## Favicon / ไอคอนเว็บไซต์

- ไฟล์ไอคอนอยู่ที่ root: `favicon.ico`, `favicon-16x16.png`, `favicon-32x32.png`, `favicon-48x48.png`
- ไฟล์ Apple/Android และ `site.webmanifest` อยู่ที่ root เช่นกัน
- `index.html` และ `feedback.html` อ้างอิงด้วย absolute path (`/favicon...`)
- `vercel.json` ตั้ง Cache-Control ให้ตรวจสอบไฟล์ใหม่เป็นระยะ ลดการค้างของไอคอนเก่า
- หากเปลี่ยนโลโก้ ให้เปลี่ยนชุดไฟล์ไอคอนและค่า `v=` ในทั้งสองหน้า
