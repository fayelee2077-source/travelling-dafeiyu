// Notes on the coffee table (补充条款四·修订一、修订二): a folder anyone at home can drop .txt notes into, who left
// it first in the file name (妈妈_11月13日.txt). The plugin reads only this folder and only its .txt files, never
// changes or deletes them; she hears the ones she has not read when she uses her tools in the little home, and
// can leave one herself (大肥鱼_11月13日_0930.txt, optionally prefixed with "[给姐姐] " when addressed to one family
// member). What she has read is kept in the home record.
// Postcard replies left from the family web page start with "[回信 #N ...]" and are linked back to trip #N.
import fs from 'node:fs'
import path from 'node:path'

export const MAX_CHARS = 300
const PER_LOOK = 5
const MINE = '大肥鱼'
const SHOW_MINE = 86400        // her own note stays on the table this long (seconds)
const MAX_READ = 65536
const REPLY_RE = /^\[回信\s*#(\d+)(?:\s+([^\]]*))?\]\s*([\s\S]*)$/
const TO_RE = /^\[(?:给|致|留给)\s*([^\]]+)\]\s*([\s\S]*)$/

const pad = (n) => String(n).padStart(2, '0')
/** "11月9日" from a unix time (local). */
export const dayText = (t) => { const d = new Date(t * 1000); return `${d.getMonth() + 1}月${d.getDate()}日` }

/** Parses "[回信 #7 雪乡] 收到啦" into { tripNo, placeHint, body } or null. */
export function parseReplyHeader(text) {
  const m = REPLY_RE.exec(String(text ?? '').trim())
  if (!m) return null
  const tripNo = Number(m[1])
  if (!Number.isInteger(tripNo) || tripNo <= 0) return null
  return { tripNo, placeHint: String(m[2] ?? '').trim(), body: String(m[3] ?? '').trim() }
}

/** Parses "[给姐姐] 记得早点睡" into { to, body } or null. */
export function parseToHeader(text) {
  const m = TO_RE.exec(String(text ?? '').trim())
  if (!m) return null
  const to = String(m[1] ?? '').trim().slice(0, 16)
  const body = String(m[2] ?? '').trim()
  if (!to || !body) return null
  return { to, body }
}

export class Notes {
  /** dir: the notes folder ('' = none); record: { data: {notes_read, note_left, trips?}, now() } of the home record. */
  constructor(dir, record) {
    this.dir = dir
    this.record = record
  }

  /** Notes she has not read, oldest first: [{file, time}]. A note edited after she read it counts as new. */
  unread() {
    if (!this.dir) return []
    let files
    try { files = fs.readdirSync(this.dir, { withFileTypes: true }) } catch { return [] }
    const read = this.record.data.notes_read
    const out = []
    for (const f of files) {
      if (!f.isFile() || path.extname(f.name).toLowerCase() !== '.txt') continue
      let time
      try { time = Math.floor(fs.statSync(path.join(this.dir, f.name)).mtimeMs / 1000) } catch { continue }
      if (Number(read[f.name] ?? -1) !== time) out.push({ file: f.name, time })
    }
    return out.sort((a, b) => a.time - b.time)
  }

  /** Up to PER_LOOK unread notes for her to read now ({from, day, text, to?, reply?}); also attaches postcard replies onto trips[].reply. */
  take() {
    const out = []
    for (const n of this.unread().slice(0, PER_LOOK)) {
      const name = n.file.slice(0, -path.extname(n.file).length)
      const from = name.split('_')[0] || name
      const text = noteText(path.join(this.dir, n.file))
      const rep = parseReplyHeader(text)
      const toHdr = !rep ? parseToHeader(text) : null
      const item = { from, day: dayText(n.time), text }
      if (rep && rep.body) {
        item.text = rep.body
        item.reply = { tripNo: rep.tripNo, place: rep.placeHint }
        const trips = this.record.data.trips
        if (Array.isArray(trips)) {
          const target = trips.find((t, idx) => (t.tripNo ?? (idx + 1)) === rep.tripNo)
          if (target) target.reply = { from, text: rep.body, at: n.time }
        }
      } else if (toHdr) {
        item.text = toHdr.body
        item.to = toHdr.to
      }
      out.push(item)
      this.record.data.notes_read[n.file] = n.time
    }
    return out
  }

  /** Scans all .txt files to backfill any postcard replies not yet stored on trips[].reply (without marking normal notes read). */
  syncReplies() {
    if (!this.dir || !Array.isArray(this.record.data.trips) || !this.record.data.trips.length) return false
    let files
    try { files = fs.readdirSync(this.dir, { withFileTypes: true }) } catch { return false }
    let updated = false
    const entries = []
    for (const f of files) {
      if (!f.isFile() || path.extname(f.name).toLowerCase() !== '.txt') continue
      let time
      try { time = Math.floor(fs.statSync(path.join(this.dir, f.name)).mtimeMs / 1000) } catch { continue }
      entries.push({ name: f.name, time })
    }
    entries.sort((a, b) => a.time - b.time)
    for (const ent of entries) {
      const text = noteText(path.join(this.dir, ent.name))
      const rep = parseReplyHeader(text)
      if (!rep || !rep.body) continue
      const from = ent.name.slice(0, -path.extname(ent.name).length).split('_')[0] || '家人'
      const target = this.record.data.trips.find((t, idx) => (t.tripNo ?? (idx + 1)) === rep.tripNo)
      if (target && (!target.reply || target.reply.at < ent.time)) {
        target.reply = { from, text: rep.body, at: ent.time }
        updated = true
      }
    }
    return updated
  }

  /** She leaves a note on the table (optionally addressed to one family member via `to`). False if it could not be written. */
  write(text, to = '') {
    if (!this.dir) return false
    const cleanTo = String(to ?? '').replace(/[\[\]\r\n/\\:*?"<>|]/g, '').trim().slice(0, 16)
    const finalContent = cleanTo ? `[给${cleanTo}] ${text}` : text
    const d = new Date(this.record.now() * 1000)
    const base = `${MINE}_${d.getMonth() + 1}月${d.getDate()}日_${pad(d.getHours())}${pad(d.getMinutes())}`
    let file = `${base}.txt`
    for (let i = 2; fs.existsSync(path.join(this.dir, file)); i++) file = `${base}_${i}.txt`
    try {
      fs.mkdirSync(this.dir, { recursive: true })
      fs.writeFileSync(path.join(this.dir, file), finalContent, { flag: 'wx' })
      this.record.data.notes_read[file] = Math.floor(fs.statSync(path.join(this.dir, file)).mtimeMs / 1000)
    } catch { return false }
    this.record.data.note_left = this.record.now()
    return true
  }

  /** What the window shows: how many she has not read, and whether a note lies on the table. */
  state() {
    const unread = this.unread().length
    return { unread, on_table: unread > 0 || this.record.now() - Number(this.record.data.note_left || 0) < SHOW_MINE }
  }
}

/** The note's words: UTF-8, on one line, at most MAX_CHARS. */
export function noteText(file) {
  let s
  try {
    const fd = fs.openSync(file, 'r')
    const buf = Buffer.alloc(MAX_READ)
    const n = fs.readSync(fd, buf, 0, MAX_READ, 0)
    fs.closeSync(fd)
    s = buf.subarray(0, n).toString('utf8')
  } catch { return '' }
  let one = ''
  for (let line of s.replace(/^\uFEFF/, '').replace(/\r/g, '').split('\n')) {
    line = line.trim()
    // Chinese lines join straight on; a space only between Latin words
    if (line) one += (one && one.codePointAt(one.length - 1) < 0x2E80 ? ' ' : '') + line
  }
  const chars = [...one]
  return chars.slice(0, MAX_CHARS).join('') + (chars.length > MAX_CHARS ? '……' : '')
}
