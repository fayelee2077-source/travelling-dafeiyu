// One-way read-only inbox for keepsake cards dropped from Dudu's Little World MUD into
// <dataDir>/world_keepsakes/*.json (《小世界宪法》第十条 & 补充条款四·修订二).
// This module NEVER writes, modifies, or deletes files, NEVER follows symlinks, caps file size at 8 KB,
// strips control characters / HTML-XML-prompt tags / paths / URLs, and exposes only 6 plain-text fields.
import fs from 'node:fs'
import path from 'node:path'

export const WORLD_CARD_KINDS = Object.freeze({
  moment: '日常片刻',
  dish: '炉火食味',
  build: '慢速共筑',
  quote: '书屋摘句',
})

const MAX_FILE_BYTES = 8192
const MAX_SCAN_FILES = 300
const MAX_TEXT_CHARS = 120
const MAX_TITLE_CHARS = 36
const MAX_PLACE_CHARS = 20

export function sanitizeCardField(raw, maxChars) {
  if (typeof raw !== 'string' && typeof raw !== 'number') return ''
  let s = String(raw)
    .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F-\u009F\u200B-\u200F\uFEFF]/g, '')
    .replace(/\s+/g, ' ')
    .replace(/<\/?[a-zA-Z_][a-zA-Z0-9_:-]{0,48}(?:\s[^<>]{0,120})?>/g, '')
    .replace(/\[(?:\/?(?:INST|SYS|SYSTEM|PROMPT|IGNORE)[^\]]*)\]/gi, '')
    .replace(/\b[a-zA-Z]:\\[^\s"'<>]+/g, '')
    .replace(/\bhttps?:\/\/[^\s"'<>]+/gi, '')
    .trim()
  const chars = Array.from(s)
  if (chars.length > maxChars) s = chars.slice(0, maxChars).join('').trim()
  return s
}

function fallbackDate(unixSeconds) {
  const d = new Date(unixSeconds * 1000)
  return `${d.getMonth() + 1}月${d.getDate()}日`
}

export function parseWorldCardObject(raw, fallbackTimeSec = 0, fallbackId = '') {
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return null
  const text = sanitizeCardField(raw.text, MAX_TEXT_CHARS)
  if (!text) return null
  const rawKind = String(raw.kind ?? 'moment').trim().toLowerCase()
  const kind = Object.prototype.hasOwnProperty.call(WORLD_CARD_KINDS, rawKind) ? rawKind : 'moment'
  const place = sanitizeCardField(raw.place || '小世界', MAX_PLACE_CHARS) || '小世界'
  const title = sanitizeCardField(raw.title || '', MAX_TITLE_CHARS) || `${place}·${WORLD_CARD_KINDS[kind]}`
  const atNum = Number(raw.at)
  const at = Number.isFinite(atNum) && atNum > 946684800 ? Math.floor(atNum) : Math.floor(fallbackTimeSec || Date.now() / 1000)
  const rawDate = sanitizeCardField(raw.date || '', 16)
  const date = /^\d{1,2}月\d{1,2}日$/.test(rawDate) ? rawDate : fallbackDate(at)
  const cleanId = sanitizeCardField(raw.id || fallbackId, 64).replace(/[^a-zA-Z0-9_-]/g, '') || `wk_${at}`
  return {
    id: cleanId,
    at,
    date,
    place,
    kind,
    kindLabel: WORLD_CARD_KINDS[kind],
    title,
    text,
  }
}

export class WorldKeepsakes {
  constructor(dir = '') {
    this.dir = typeof dir === 'string' ? dir.trim() : ''
    this.#cache = new Map() // fileName -> { sig, card }
    this.#sorted = []
    this.#fp = ''
  }

  #cache
  #sorted
  #fp

  refresh() {
    if (!this.dir) {
      this.#cache.clear()
      this.#sorted = []
      this.#fp = ''
      return ''
    }
    let dirStat
    try {
      dirStat = fs.lstatSync(this.dir)
    } catch {
      this.#cache.clear()
      this.#sorted = []
      this.#fp = ''
      return ''
    }
    if (dirStat.isSymbolicLink() || !dirStat.isDirectory()) {
      this.#cache.clear()
      this.#sorted = []
      this.#fp = ''
      return ''
    }

    let entries
    try {
      entries = fs.readdirSync(this.dir, { withFileTypes: true })
    } catch {
      return this.#fp
    }

    const candidates = []
    for (const ent of entries) {
      if (!ent.isFile()) continue
      const name = ent.name
      if (!name.toLowerCase().endsWith('.json')) continue
      if (name.includes('..') || name.includes('/') || name.includes('\\')) continue
      const full = path.join(this.dir, name)
      try {
        const lst = fs.lstatSync(full)
        if (lst.isSymbolicLink() || !lst.isFile()) continue
        if (lst.size <= 2 || lst.size > MAX_FILE_BYTES) continue
        candidates.push({ name, full, mtimeMs: Math.floor(lst.mtimeMs), size: lst.size })
      } catch {
        // ignore transient file removal
      }
    }

    candidates.sort((a, b) => b.mtimeMs - a.mtimeMs || b.name.localeCompare(a.name))
    const bounded = candidates.slice(0, MAX_SCAN_FILES)
    const fp = bounded.map((c) => `${c.name}:${c.mtimeMs}:${c.size}`).join('|')
    if (fp === this.#fp) return this.#fp

    const nextCache = new Map()
    const cards = []
    const seenIds = new Set()
    for (const item of bounded) {
      const sig = `${item.mtimeMs}:${item.size}`
      const hit = this.#cache.get(item.name)
      let card = hit && hit.sig === sig ? hit.card : null
      if (!card) {
        try {
          const raw = JSON.parse(fs.readFileSync(item.full, 'utf8'))
          card = parseWorldCardObject(raw, Math.floor(item.mtimeMs / 1000), item.name.slice(0, -5))
        } catch {
          card = null
        }
      }
      if (card && !seenIds.has(card.id)) {
        seenIds.add(card.id)
        nextCache.set(item.name, { sig, card })
        cards.push(card)
      }
    }

    cards.sort((a, b) => b.at - a.at || b.id.localeCompare(a.id))
    this.#cache = nextCache
    this.#sorted = cards
    this.#fp = fp
    return this.#fp
  }

  fingerprint() {
    return this.refresh()
  }

  count() {
    this.refresh()
    return this.#sorted.length
  }

  list(limit = 60, kind = '') {
    this.refresh()
    const k = String(kind || '').trim().toLowerCase()
    const src = k && Object.prototype.hasOwnProperty.call(WORLD_CARD_KINDS, k)
      ? this.#sorted.filter((c) => c.kind === k)
      : this.#sorted
    const cap = Math.min(Math.max(Number(limit) || 60, 1), 200)
    return src.slice(0, cap).map((c) => ({ ...c }))
  }
}
