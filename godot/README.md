# นักล่าแก้ว (เวอร์ชัน Godot)

พอร์ตจากเวอร์ชัน JavaScript เดิม (ดูได้ใน git commit 12d6681) มาเป็น **Godot 4.7** เขียนด้วย GDScript ระบบเกมเหมือนเดิมทุกอย่าง

## เปิดโปรเจกต์
1. ดาวน์โหลด Godot 4.7 (ตัวธรรมดา ไม่ใช่ .NET) จาก https://godotengine.org/download
2. เปิด Godot > Import > เลือกไฟล์ `project.godot` ในโฟลเดอร์นี้
3. กด F5 เพื่อเล่น

ปุ่ม: ลากเมาส์/นิ้ว = เดิน · WASD/ลูกศร = เดิน · 1–4 = สกิล · Q = ยา

## โครงสร้าง
| ไฟล์ | เนื้อหา | มาจาก (เว็บ) |
|---|---|---|
| scripts/data.gd | ตารางข้อมูลทั้งหมด (อาคาร โซน มอน ของ สกิล เควสต์ อาคารด่าน กาชา สีชุด) | 00, 04, 07, 08, 14 |
| scripts/state.gd (autoload `G`) | เซฟ ค่าพลัง ของ ตีบวก ย่อย กาชา เควสต์ | 04, 08, 10, 11 |
| scripts/world.gd (autoload `W`) | ฮีโร่ มอน ต่อสู้ สกิล ออโต้ โซน อาคารด่าน | 06, 07, 09 |
| scripts/nav.gd | ตารางเดินได้/ไม่ได้ + A* (AStarGrid2D ของ Godot) | 03 |
| scripts/painter.gd | ตัวช่วยวาดแบบ Canvas 2D (save/translate/rotate) | 13 |
| scripts/art.gd | วาดฮีโร่ ดาบ ชุด มอน สัตว์เลี้ยง | 14, 15, 16 |
| scripts/world_map.gd | วาดแผนที่โรงเรียนและในอาคาร | 01, 07 |
| scripts/fx.gd | เอฟเฟกต์ (ชั้นแสงแบบ additive, ตัวเลขดาเมจ, ของตก) | 16 |
| scripts/actor.gd | โหนดของแต่ละตัว (Y-sort บังกันเอง) | 16 |
| scripts/ui.gd | HUD จอยสติ๊ก กระเป๋า ตีบวก ค่าพลัง สกิล แผนที่ กาชา เมนูเริ่ม | index.html, css, 10–12 |
| scripts/sfx.gd (autoload `Sfx`) | สังเคราะห์เสียงแบบเดียวกับ WebAudio | 05 |
| scripts/main.gd | ประกอบฉาก กล้อง แสง | 17 |

## ภาพที่ดีขึ้นจากเวอร์ชันเว็บ
- แสงจริงของ Godot: โทนสีต่อโซน (CanvasModulate) + แสงอุ่นรอบตัวฮีโร่ (PointLight2D)
- ชั้นเอฟเฟกต์แบบ additive ทำให้แสง ออร่า ประกาย สว่างเรืองจริง
- แสงไฟหน้าต่างอาคาร พื้นหญ้ามีลาย กระจกหน้าต่างมีเงา ขอบจอมืด (vignette)
- ของตกแสดงเป็นรูปไอเทมจริงแทนอีโมจิ หลอดเลือดมอนไล่สี

## ทดสอบอัตโนมัติ
`godot --path . -- --test` จะเริ่มเกมใหม่ เล่นเอง เปิดทุกเมนู แล้วเซฟภาพไว้ใน user:// (ทับเซฟใน Godot)

## ส่งออก (Export)
Project > Export ต้องดาวน์โหลด Export Templates ก่อน (Editor > Manage Export Templates)
ใช้ renderer แบบ Compatibility จึงส่งออกได้ทั้ง Web, Android, Windows

### เว็บ
- มี preset ชื่อ "Web" อยู่แล้ว (export_presets.cfg) แบบไม่ใช้ threads จึงวางบนเว็บโฮสต์ธรรมดาได้เลย
- Project > Export > Web > Export Project ไฟล์จะออกที่หน้าแรกของ repo (โฟลเดอร์แม่) ซึ่ง GitHub Pages เปิดอยู่
- หรือใช้คำสั่ง: `godot --headless --path . --export-release "Web" ../index.html`
- ทดสอบในเครื่อง: `python -m http.server 8060 --directory ..` แล้วเปิด http://localhost:8060
  (ดับเบิลคลิก index.html ตรงๆ ไม่ได้ ต้องผ่านเว็บเซิร์ฟเวอร์)
- ขึ้นเว็บจริง: commit แล้ว push ขึ้น GitHub ได้เลย (หรือ zip ไฟล์ index.* ทั้งหมดไปลง itch.io / Netlify)

## หมายเหตุ
- ฟอนต์ Mitr (fonts/) ใช้สัญญาอนุญาต SIL OFL ดู fonts/OFL.txt
- อีโมจิ (🪙💠🎟️) ใช้ฟอนต์ Noto Emoji (ขาวดำ, SIL OFL) ที่ใส่มา จึงแสดงได้ทุกที่รวมทั้งเว็บ
- เซฟเก็บที่ user://mvsk4.json (บนเว็บอยู่ในเบราว์เซอร์)
