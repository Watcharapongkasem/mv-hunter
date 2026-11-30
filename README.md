# นักล่าแก้ว

เกม ARPG เก็บเลเวลในโรงเรียนเนตรแก้ววิทยา (โรงเรียนสมมติ) สร้างด้วย **Godot 4.7**

**เล่นบนเว็บ:** https://watcharapongkasem.github.io/mv-hunter/

## โครงสร้าง repo
| ที่อยู่ | คืออะไร |
|---|---|
| `godot/` | โปรเจกต์ Godot (โค้ดเกมทั้งหมด) ดูรายละเอียดใน [godot/README.md](godot/README.md) |
| `index.html`, `index.wasm`, `index.pck`, `index.js` ฯลฯ | เกมที่ export เป็นเว็บแล้ว GitHub Pages เปิดจากตรงนี้ **อย่าแก้ไฟล์เหล่านี้ด้วยมือ** |

## แก้เกมแล้วอัปเว็บ
1. เปิด `godot/project.godot` ใน Godot แล้วแก้เกม
2. Project > Export > Web > **Export Project** (preset ตั้งให้ส่งไฟล์มาที่หน้าแรกของ repo อยู่แล้ว)
3. `git add -A` → `git commit -m "..."` → `git push` รอประมาณ 1–2 นาที เว็บจะอัปเดตเอง

## ประวัติ
เวอร์ชันแรกเขียนด้วย HTML5 Canvas + JavaScript ล้วน ถูกแทนที่ด้วยเวอร์ชัน Godot แล้ว
ถ้าต้องการดูโค้ดเดิม: `git show 12d6681:js/09-combat.js` หรือ `git checkout 12d6681 -- js css index.html`

## หมายเหตุ
เกมสมมติ ชื่อโรงเรียน อาคาร และถนนทั้งหมดแต่งขึ้น
แต่ตำแหน่งและรูปทรงอาคารบนแผนที่ (`godot/scripts/data.gd`) ยังอิงผังของโรงเรียนจริง
