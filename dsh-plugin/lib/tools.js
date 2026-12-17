// The companion's own tools for the little home (supplement 4): she decides whether to use them. They only
// act on the little home (its record kept by this plugin, lib/home.js; the window or web page shows it); no
// QQ, no network, no other files, and the plugin never calls them by itself. Results are plain facts in
// Chinese, worded here from the home's report.
import { PACK_ITEMS, cleanCompanion, cleanRecipient, isShortTrip, parsePackItems } from './home.js'

const WEATHER = {
  clear: '晴', cloudy: '多云', rain: '下雨', snow: '下雪',
  storm: '大雨', blizzard: '大雪', aurora: '极光雪夜', leaves: '秋风落叶',
}
const SEASON = { spring: '春天', summer: '夏天', autumn: '秋天', winter: '冬天' }
const ALIASES = {
  西湖: 'hangzhou', 杭州西湖: 'hangzhou',
  鼓浪屿: 'xiamen', 厦门鼓浪屿: 'xiamen',
  中国雪乡: 'xuexiang', 东北雪乡: 'xuexiang', 雪乡: 'xuexiang',
  外滩: 'shanghai', 上海外滩: 'shanghai', 东方明珠: 'shanghai', 东方明珠塔: 'shanghai',
  南尖岩: 'suichang', 丽水: 'suichang', 丽水遂昌: 'suichang',
  萧山: 'xianghu', 萧山湘湖: 'xianghu', 杭州湘湖: 'xianghu',
  胡同: 'beijing', 北京胡同: 'beijing', 四合院: 'beijing',
  城墙: 'xian', 西安城墙: 'xian', 古城墙: 'xian',
  漓江: 'guilin', 桂林漓江: 'guilin', 阳朔: 'guilin',
  洱海: 'dali', 大理洱海: 'dali', 苍山: 'dali', 苍山洱海: 'dali',
  宽窄巷子: 'chengdu', 竹林茶铺: 'chengdu', 成都茶铺: 'chengdu',
  鸣沙山: 'dunhuang', 月牙泉: 'dunhuang', 敦煌鸣沙山: 'dunhuang',
  冰雪大世界: 'harbin', 哈尔滨冰雪大世界: 'harbin', 冰灯: 'harbin',
  天池: 'changbaishan', 长白山温泉: 'changbaishan',
  北极村: 'mohe', 漠河北极村: 'mohe',
  栈桥: 'qingdao', 青岛海边: 'qingdao', 青岛栈桥: 'qingdao',
  赛里木湖: 'sailimu', 新疆: 'sailimu', 新疆赛里木湖: 'sailimu', 伊犁: 'sailimu',
  花鸟岛: 'huaniaodao', 舟山: 'huaniaodao', 花鸟岛灯塔: 'huaniaodao', 舟山花鸟岛: 'huaniaodao',
  小樽: 'otaru', 小樽运河: 'otaru', 北海道: 'otaru', 北海道小樽: 'otaru',
  景德镇: 'jingdezhen', 古窑: 'jingdezhen', 瓷坊: 'jingdezhen', 景德镇古窑: 'jingdezhen', 古窑瓷坊: 'jingdezhen',
  拉萨: 'lhasa', 布达拉宫: 'lhasa', 西藏: 'lhasa', 拉萨布达拉宫: 'lhasa',
  重庆: 'chongqing', 洪崖洞: 'chongqing', 嘉陵江: 'chongqing', 山城: 'chongqing', 重庆洪崖洞: 'chongqing',
  三亚: 'sanya', 海南: 'sanya', 椰林海湾: 'sanya', 亚龙湾: 'sanya', 天涯海角: 'sanya', 三亚海边: 'sanya',
  京都: 'kyoto', 岚山: 'kyoto', 渡月桥: 'kyoto', 京都岚山: 'kyoto', 岚山渡月桥: 'kyoto',
  阿勒泰: 'altay', 禾木: 'altay', 禾木雪村: 'altay', 阿勒泰禾木: 'altay', 禾木村: 'altay',
  洛阳: 'luoyang', 应天门: 'luoyang', 洛阳应天门: 'luoyang', 神都: 'luoyang', 洛邑: 'luoyang',
  附近公园: 'park', 小公园: 'park', 去公园: 'park', 公园: 'park',
}
const CLOSED = '《旅行的大肥鱼》的小家现在没打开，看不到也去不了小家。'

const TEXT_OUT = {
  schema: { type: 'object', additionalProperties: true, properties: { text: { type: 'string', required: true } } },
  render: (_args, value) => [
    { type: 'text', text: value.text },
    ...(value.image ? [{ type: 'image', attachment: { ...value.image } }] : []),
  ],
}

const pad = (n) => String(n).padStart(2, '0')
const clock = (h) => `${Math.floor(h)}:${pad(Math.floor((h % 1) * 60))}`
const day = (t) => { const d = new Date(t * 1000); return `${d.getMonth() + 1}月${d.getDate()}日` }
const when = (t) => { const d = new Date(t * 1000); return `${day(t)} ${d.getHours()}:${pad(d.getMinutes())}` }

/** The little home as she would see it, from the frame's report; full adds what she can do and where she can go. */
export function describe(w, full = true) {
  const sky = w.weather ? `，${WEATHER[w.weather] ?? w.weather}` : ''
  const lines = [`小家这会儿是 ${clock(w.hour)}，${SEASON[w.season] ?? w.season}${sky}。`]
  if (!w.weather && w.today_weather?.name) {
    const sev = w.today_weather.severe ? '，今天天气恶劣不宜出门' : ''
    lines.push(`今天家里的天气是${w.today_weather.name}（全天固定：${w.today_weather.hint}${sev}）。`)
  }
  if (w.special_day?.name) {
    lines.push(`今天是${w.special_day.name}：${w.special_day.note}。`)
  }
  if (w.away) {
    const tripSky = w.away.weather ? `（那边天气：${WEATHER[w.away.weather] ?? w.away.weather}）` : ''
    const withWho = w.away.companion ? `和${w.away.companion}一起` : ''
    const gearTxt = w.away.gear?.length ? `随身行囊带了：${w.away.gear.join('、')}。` : ''
    const road = w.away.roadNote ? `路上小记：「${w.away.roadNote}」。` : ''
    if (w.away.short_trip) {
      const scenic = w.away.scenic ? `公园这会儿：「${w.away.scenic}」。` : ''
      lines.push(`你正在${withWho}${w.away.name}散步透透气${tripSky}（大约 ${when(w.away.back)} 回家，短途散步不寄明信片，回来会带一张随手拍和当季小拾物进小抽屉）。${gearTxt}${road}${scenic}`)
    } else {
      const toText = w.away.to ? `寄给${w.away.to}的` : ''
      const card = w.away.postcard ? `${toText}明信片已经寄到了。`
        : w.away.wrote ? `${toText}明信片还在路上，背面写了你的话。` : `${toText}明信片还在路上，背面还没写字。`
      const dual = w.away.companion ? `明信片落款会签上你和${w.away.companion}两个人的名字。` : ''
      const scenic = w.away.scenic ? `路上的风物小注：「${w.away.scenic}」（会印在明信片背面角落，给你参考）。` : ''
      lines.push(`你正在${withWho}${w.away.name}旅行${tripSky}（${day(w.away.left)}出发，大约 ${when(w.away.back)} 回家）。${gearTxt}${road}${card}${dual}${scenic}`)
    }
  } else if (w.leaving) {
    lines.push('你正往院门走，要出门了。')
  } else if (w.inside && w.doing) {
    const why = w.doing.reason ? `，${w.doing.reason}` : ''
    const now = w.doing.arrived === false ? `正走去${w.doing.name}` : `正在${w.doing.name}`
    lines.push(`你在小家里，${now}（还剩大约 ${w.doing.minutes_left} 分钟${why}）。`)
  } else if (w.inside) {
    lines.push(`你在小家里${w.at ? `（${w.at}）` : ''}。`)
  } else {
    lines.push('你现在不在小家里，房子空着，门关着，灯也没开。')
  }
  if (!w.away && w.last_return?.text) {
    const rest = w.afterglow?.minutes_left ? `；刚回家还在歇脚整理（再歇约 ${w.afterglow.minutes_left} 分钟才能再出门）` : ''
    lines.push(`回家余韵：${w.last_return.text}（第 ${w.last_return.tripNo} 趟${rest}）。`)
  }
  if (!w.away && w.last_wish_fulfilled?.name) {
    lines.push(`心愿达成：第 ${w.last_wish_fulfilled.tripNo} 趟终于去了心愿单里的「${w.last_wish_fulfilled.name}」，已经从心愿单里圆满划掉了。`)
  }
  if (w.wishlist?.length) {
    const wItems = w.wishlist.map((x) => `${x.name}${x.reason ? `（${x.reason}）` : ''}`)
    lines.push(`你的旅行心愿单（${w.wishlist.length} 个）：${wItems.join('、')}。`)
    if (!w.away) {
      const readyNames = w.wishlist.filter((x) => x.ready).map((x) => `「${x.name}」`)
      if (readyNames.length) {
        lines.push(`心愿单提示：心愿单里的${readyNames.join('、')}现在季节和天气都合适，随时可以出发了。`)
      }
    }
  }
  if (w.trips || w.postcards) {
    const wallCount = w.wall_postcards ?? w.postcards
    if (wallCount || !w.sent_to?.length) {
      const shown = w.wall?.length ? `：${w.wall.join('、')}${wallCount > w.wall.length ? `（墙上挂满了，只挂得下最新的 ${w.wall.length} 张）` : ''}` : ''
      lines.push(`已经旅行回来 ${w.trips} 次，明信片墙上有 ${wallCount} 张明信片${shown}。`)
    } else {
      lines.push(`已经旅行回来 ${w.trips} 次，明信片墙上还没有留给小家自己的明信片。`)
    }
    if (w.postcards_by_place?.length > 1) {
      lines.push(`明信片按地方分：${w.postcards_by_place.join('、')}。`)
    }
    if (w.sent_to?.length) {
      lines.push(`另外还专门寄出过明信片给：${w.sent_to.join('、')}（不占你的墙面，都在旅行相册里）。`)
    }
  }
  if (w.milestones?.wide_wall) {
    const badges = ['宽幅明信片墙（可挂 12 张）', '纪念品柜扩容新层']
    if (w.milestones.footprint_map) {
      const visitedCount = w.milestones.visited_places?.length ?? 0
      const totalCount = w.milestones.total_places ?? 0
      badges.push(`墙上「去过的地方」足迹小地图（已点亮 ${visitedCount}/${totalCount} 处）`)
    }
    lines.push(`旅行里程碑彩蛋已解锁：${badges.join('、')}。`)
  }
  if (w.pinned_photos?.length) {
    const pText = w.pinned_photos.map((p) => `#${p.tripNo} ${p.short ?? p.name}${p.companion ? `（和${p.companion}同行）` : ''}`).join('、')
    lines.push(`墙上的照片角挂着 ${w.pinned_photos.length} 张你挑出来的照片：${pText}。`)
  }
  if (w.strolls) {
    lines.push(`去附近公园散过步 ${w.strolls} 次${w.last_stroll ? `（最近一次：${w.last_stroll}）` : ''}。`)
  }
  const shelf = w.shelf?.length ? w.shelf : w.souvenirs
  if (shelf?.length) lines.push(`纪念品柜里有：${shelf.join('、')}。`)
  if (w.drawer?.length) {
    const recentFinds = w.drawer.slice(-6).reverse().map((d) => `${d.name}（${d.day ?? day(d.at)}·#${d.tripNo}）`)
    lines.push(`小拾物抽屉里收着 ${w.drawer.length} 样捡来的小东西：${recentFinds.join('、')}。`)
  }
  if (w.table_gift) {
    lines.push(`桌上正摆着你给${w.table_gift.to}准备的${w.table_gift.item}${w.table_gift.message ? `（附言：「${w.table_gift.message}」）` : ''}。`)
  }
  if (!w.away && w.stove_warm?.dish) {
    lines.push(`厨房灶台上还留着余温（刚做好的${w.stove_warm.dish}温在锅里，锅沿还暖乎乎的）。`)
  }
  if (w.world_keepsakes?.length) {
    const latest = w.world_keepsakes[0]
    const totalWk = w.world_keepsakes_count ?? w.world_keepsakes.length
    lines.push(`书桌的「远方信匣」里收着 ${totalWk} 张你从小世界寄回来的字卡（最近一张：${latest.date}·${latest.place}「${latest.title}」）。`)
  }
  if (w.gifts?.length) {
    lines.push(`送出过的心意：${w.gifts.join('、')}。`)
  }
  if (w.magazine) {
    lines.push(`茶几上放着一本《${w.magazine.name}》旅行杂志（用户放的${w.magazine.new ? '，你第一次看到' : ''}）。`)
  }
  if (w.notes?.length) {
    lines.push(`茶几上有 ${w.notes.length} 张给你的纸条（家里人放在茶几纸条文件夹里的）：`)
    for (const n of w.notes) {
      if (n.reply?.tripNo) {
        const where = n.reply.place ? `（${n.reply.place}）` : ''
        lines.push(`- ${n.from}回了你第 ${n.reply.tripNo} 趟${where}的明信片（${n.day}）：${n.text || '（空白）'}`)
      } else {
        lines.push(`- ${n.from}留的（${n.day}）：${n.text || '（空白的纸条）'}`)
      }
    }
  }
  if (w.notes_waiting) {
    lines.push(w.inside ? `茶几上还有 ${w.notes_waiting} 张纸条，下次再看。`
      : `茶几上有 ${w.notes_waiting} 张你还没看的纸条，${w.away ? '回家以后' : '进了小家'}才能看。`)
  }
  if (w.outfit && !w.away) {
    const others = (w.outfits ?? []).filter((o) => o !== w.outfit)
    lines.push(`你穿着${w.outfit}。${full && w.inside && others.length ? `衣柜里还有：${others.join('、')}。` : ''}`)
  }
  if (w.wardrobe_unlocks?.length && !w.away) {
    const unlocked = w.wardrobe_unlocks.filter((u) => u.unlocked)
    if (unlocked.length) {
      lines.push(`衣柜里解锁的旅途小配饰（${unlocked.length}/${w.wardrobe_unlocks.length}）：${unlocked.map((u) => `${u.name}（去过${u.placeName}解锁）`).join('、')}。`)
    }
  }
  if (!w.away && w.pack?.length) {
    lines.push(`门口玄关的小行囊篮里已经备好了：${w.pack.map((it) => `${it.name}（${it.effect}）`).join('；')}。`)
  } else if (full && !w.away && w.pack_catalog?.length) {
    lines.push(`出门前可以用 little_home_pack 往小行囊里装最多 2 样装备：${w.pack_catalog.map((it) => it.short).join('、')}。`)
  }
  if (full && w.inside && w.activities?.length) lines.push(`在小家里能做的事：${w.activities.join('、')}。`)
  if (full && !w.away) {
    if (w.today_weather?.severe) {
      const stormUmbrella = w.today_weather.kind === 'storm' && w.indoor_places?.length
        ? `（如果行囊里装上「晴雨小折伞」，仍可以撑伞去室内目的地：${w.indoor_places.map((p) => p.name).join('、')}）`
        : ''
      lines.push(`今天外面${w.today_weather.name}，不适合出门远行或公园散步${stormUmbrella}。`)
    } else {
      if (w.places?.length) lines.push(`能去旅行的地方：${w.places.map((p) => p.name).join('、')}。`)
      if (w.today_weather?.kind === 'rain' && w.indoor_places?.length) {
        lines.push(`今天下着小雨，去室内手艺工坊或茶铺也很舒服：${w.indoor_places.map((p) => p.name).join('、')}。`)
      }
      if (w.seasonal_places?.length) {
        const sText = w.seasonal_places.map((p) => `${p.name}（${(p.seasons ?? []).map((s) => SEASON[s] ?? s).join('/')}开放）`).join('、')
        lines.push(`等换季才开放的地方：${sText}。`)
      }
      if (w.can_stroll) {
        const hasUmb = (w.pack ?? []).some((x) => x.id === 'umbrella')
        lines.push(w.today_weather?.kind === 'rain'
          ? (hasUmb
              ? '今天外面下着小雨，你的行囊里已经备好了晴雨小折伞，随时可以撑伞去公园雨中散步。'
              : '今天外面下着小雨，没带伞去散步会自动留在屋里窗边看雨（想雨中散步可以先装上「晴雨小折伞」）。')
          : '如果不想跑远，也可以用 little_home_stroll 去附近公园走走（大约两小时就回来）。')
      }
    }
  }
  return lines.join('\n')
}

const WHY = {
  away: (w) => `你正在${w.away?.name ?? '外面'}${w.away?.short_trip ? '散步' : '旅行'}，回来以前做不了这件事。`,
  leaving: () => '你正往院门走，要出门了。',
  already_inside: () => '你已经在小家里了。',
  not_inside: () => '你本来就不在小家里。',
  resting_after_trip: (w) => `你刚从${w.afterglow?.name ?? '外面'}回来不久，正在小家里歇脚整理行李和照片（大约还要歇 ${w.afterglow?.minutes_left ?? 30} 分钟才能再出门；在屋里做事、送纪念品、挂照片、写纸条都可以）。`,
  bad_weather: (w) => `今天外面${w.today_weather?.name ?? '风雨太大'}，不适合出门远行或散步，留在小家里听雨看雪、喝杯热茶更安心。`,
  unknown_place: (w) => `现在去不了那里。${w.places?.length ? `能去的地方：${w.places.map((p) => p.name).join('、')}。` : ''}`,
  wrong_season: (w) => {
    const closed = w.seasonal_places?.map((p) => `${p.name}（${(p.seasons ?? []).map((s) => SEASON[s] ?? s).join('/')}）`).join('、')
    return `现在是${SEASON[w.season] ?? '这个季节'}，那个地方要等对的季节才去得了${closed ? `（${closed}）` : ''}。${w.places?.length ? `这会儿能去的地方：${w.places.map((p) => p.name).join('、')}。` : ''}`
  },
  not_away: () => '你现在没有在外面旅行或散步。',
  short_trip_no_postcard: () => '你只是在附近公园散步，很快就回家了，不用寄明信片。',
  postcard_sent: () => '这次的明信片已经寄到了，改不了了。',
  outside: () => '你现在不在小家里，先进去才能在里面做事。',
  unknown_activity: (w) => `小家里没有这件事可做。${w.activities?.length ? `能做的事：${w.activities.join('、')}。` : ''}`,
  missing_recipient: () => '要写清楚送给谁（比如 妈妈、姐姐）。',
  no_souvenir: (w) => `你现在的纪念品柜里没有这件东西可送。${w.souvenirs?.length ? `目前柜子里有：${w.souvenirs.join('、')}。` : '目前柜子里还没有带回来的纪念品。'}`,
  wishlist_full: (w) => `你的心愿单已经记满 ${w.wishlist?.length ?? 5} 个地方了，可以先去实现一个或移掉一个再添新的。`,
  empty_wish: () => '要写清楚想记进（或移出）心愿单的地方名字。',
  not_in_wishlist: () => '你的心愿单里没有这个地方。',
  short_trip_not_wish: () => '附近公园随时都能去散步，不用特意记进远行心愿单。',
  no_trip_photo: () => '还没有找到那一趟带回来的旅行照片，等旅行带回照片后就能挑出来挂墙了。',
  pin_wall_full: () => '墙上的照片角已经挂满 6 张精选照片了，想换新的可以先取下一张（unpin: true）。',
  minimized: () => '小家的窗口现在缩到任务栏里了，拍不到画面。',
  empty_note: () => '纸条上要写点什么才行。',
  note_failed: () => '纸条没放上去（小家的纸条文件夹写不进去）。',
  no_postcard_yet: (w) => `你正在${w.away?.name ?? '外面'}，小家里没人；那边的风景画还没准备好。`,
  closed: () => '小家的画面现在没打开（《旅行的大肥鱼》窗口和 DSH 里的小家页面都没开），拍不到照片。',
  unknown_outfit: (w) => `衣柜里没有这套衣服。${w.outfits?.length ? `有：${w.outfits.join('、')}。` : ''}`,
  already_wearing: (w) => `你身上穿的就是${w.outfit ?? '这套'}。`,
  unknown_pack_item: () => `小行囊里只有这四样随身装备可选（最多装 2 样）：${Object.values(PACK_ITEMS).map((it) => `${it.name}（${it.effect}）`).join('；')}。`,
}
const OUTFIT_WORDS = [
  [/女仆|围裙|平时|原来/, 'maid'], [/冬|围巾|毛线帽|外套|雪地/, 'winter'],
  [/夏|草帽|薄衫|短袖|凉鞋|海边/, 'summer'], [/雨|黄/, 'rain'],
]

export function createTools(request, attach = async () => undefined, places = {}) {
  const placeNames = { ...ALIASES }
  for (const [id, p] of Object.entries(places)) {
    for (const n of [p.name, p.short, p.name?.replace(/·/g, '')]) if (n) placeNames[n] = id
  }
  const shorts = Object.entries(places).filter(([id, p]) => !isShortTrip(id, p)).map(([id, p]) => p.short ?? id)
  const list = shorts.length > 1 ? `${shorts.slice(0, -1).join('、')} 或 ${shorts.at(-1)}` : shorts.join('')
  const run = async (message, done, { timeoutMs, full = false } = {}) => {
    let reply
    try { reply = await request(message, timeoutMs) } catch { return { text: CLOSED } }
    const w = reply.world ?? {}
    const head = reply.ok ? await done(w, reply) : (WHY[reply.why]?.(w) ?? '这件事现在做不了。')
    const part = typeof head === 'object' ? head : { text: head }
    const home = describe(w, full || !reply.ok)
    return { ...part, text: part.text ? `${part.text}\n\n${home}` : home }
  }
  const words = (value) => (typeof value === 'string' ? value.trim().slice(0, 300) : '')
  return [
    {
      name: 'little_home_look',
      description: '看看你在《旅行的大肥鱼》小家里的近况：今天的天气与节日、你在不在家、在不在旅行或散步、回家余韵与歇脚状态、旅行心愿单、墙上的照片角、明信片分组与纪念品柜、小拾物抽屉、茶几上的纸条与家人回信（想翻看每一趟旅行详情可用 little_home_journal）。只看不动。',
      parameters: {},
      isConcurrencySafe: () => true,
      execute: () => run({ t: 'cmd', op: 'look' }, () => '', { full: true }),
    },
    {
      name: 'little_home_journal',
      description: '翻看你在《旅行的大肥鱼》里的《旅途手账》与书桌「远方信匣」回忆：按时间回顾每一趟远行和公园散步的详情与家人回信，也能翻看你从小世界寄回小家的留念字卡。可按同行人、季节、地点或来源（source: trips / world / all）筛选。只看不动。',
      parameters: {
        companion: { type: 'string', description: '按同行人筛选（可选，例如 妈妈、姐姐、独自；不填看全部）' },
        season: { type: 'string', description: '按季节筛选（可选：春 / 夏 / 秋 / 冬）' },
        place: { type: 'string', description: '按地点筛选（可选，例如 阿勒泰、洛阳、西湖、湖边）' },
        source: { type: 'string', description: '看哪部分回忆：all（旅途手账+小世界字卡，默认）/ trips（仅旅途）/ world（仅小世界字卡）' },
        limit: { type: 'number', description: '最多翻看最近几条（默认 15，最多 60）' },
      },
      isConcurrencySafe: () => true,
      execute: (args) => {
        const companion = String(args.companion ?? '').trim()
        const season = String(args.season ?? '').trim()
        const rawPlace = String(args.place ?? '').trim()
        const rawSource = String(args.source ?? 'all').trim().toLowerCase()
        const source = rawSource === 'world' || rawSource === '小世界' ? 'world'
          : (rawSource === 'trips' || rawSource === '旅途' ? 'trips' : 'all')
        const resolvedPlace = rawPlace ? (placeNames[rawPlace] ?? rawPlace) : ''
        const limit = Number(args.limit) > 0 ? Math.min(Math.floor(Number(args.limit)), 60) : 15
        return run({
          t: 'cmd', op: 'journal',
          ...(companion ? { companion } : {}),
          ...(season ? { season } : {}),
          ...(resolvedPlace ? { place: resolvedPlace } : {}),
          limit,
        }, (_w, reply) => {
          const j = reply.journal ?? {}
          const wkAll = Array.isArray(j.world_keepsakes) ? j.world_keepsakes : []
          const wkFiltered = rawPlace
            ? wkAll.filter((c) => c.place.includes(rawPlace) || c.title.includes(rawPlace) || c.text.includes(rawPlace))
            : wkAll
          const wkCount = j.world_keepsakes_count ?? wkAll.length
          const wkSummary = wkCount > 0 ? `，书桌「远方信匣」收着 ${wkCount} 张小世界字卡` : ''
          const head = `《旅途手账》总览：累计远行 ${j.long_trips ?? 0} 趟、公园散步 ${j.strolls ?? 0} 次，已点亮 ${j.visited_count ?? 0}/${j.total_places ?? 0} 处远方${j.companions?.length ? `，曾和${j.companions.join('、')}结伴同行` : ''}${wkSummary}。`
          const formatWk = (list) => list.map((c) => `- [${c.kindLabel}] ${c.date} · 小世界·${c.place}「${c.title}」：${c.text}`).join('\n')
          if (source === 'world') {
            if (!wkFiltered.length) {
              return `${head}\n书桌的「远方信匣」里还没有${rawPlace ? '匹配该地点的' : ''}小世界字卡。`
            }
            return `${head}\n\n【书桌「远方信匣」· 小世界字卡】\n${formatWk(wkFiltered)}`
          }
          const entries = j.entries ?? []
          if (!entries.length) {
            const wkTail = source === 'all' && wkFiltered.length
              ? `\n\n【书桌「远方信匣」· 小世界字卡】\n${formatWk(wkFiltered.slice(0, 8))}`
              : ''
            return (companion || season || rawPlace)
              ? `${head}\n没有找到符合筛选条件的旅途手账记录。${wkTail}`
              : `${head}\n手账本还是空白的，等第一次出门旅行或去公园散步后就会记下第一页。${wkTail}`
          }
          const rows = entries.map((e) => {
            const tags = [
              SEASON[e.season] ?? e.season,
              WEATHER[e.weather] ?? e.weather,
              e.companion ? `与${e.companion}同行` : '独自出发',
              ...(e.ongoing ? ['旅途中'] : []),
              ...(e.wishFulfilled ? ['心愿圆梦'] : []),
              ...(e.photoPinned ? ['照片上墙'] : []),
            ].filter(Boolean).join('·')
            const gearPart = e.gear?.length ? `｜行囊：${e.gear.join('、')}` : ''
            const fitPart = e.outfit ? `｜穿搭：${e.outfit}` : ''
            const msgPart = e.message ? `\n  手写寄语${e.to ? `（寄给${e.to}）` : ''}：「${e.message}」` : ''
            const roadPart = !e.message && e.roadNote ? `\n  路上随记：「${e.roadNote}」` : ''
            const loot = []
            if (e.souvenir) loot.push(`${e.bonusSouvenir ? '两份' : ''}${e.souvenir}${e.gifted ? `（已送给${e.gifted}）` : ''}`)
            if (e.find) loot.push(`小拾物：${e.find}${e.bonusFind ? `、${e.bonusFind}` : ''}`)
            const lootPart = loot.length ? `\n  带回：${loot.join('；')}` : ''
            const replyPart = e.reply?.text ? `\n  ${e.reply.from}回信：「${e.reply.text}」` : ''
            return `- 第 #${e.tripNo} 趟 · ${e.date} · ${e.placeName}（${tags}${fitPart}${gearPart}）${msgPart}${roadPart}${lootPart}${replyPart}`
          })
          const more = (j.matched ?? entries.length) > entries.length
            ? `\n（共匹配 ${j.matched} 条，这里展示了最近的 ${entries.length} 条）`
            : ''
          const wkBlock = source === 'all' && !companion && !season && wkFiltered.length
            ? `\n\n【书桌「远方信匣」· 小世界字卡（最近 ${Math.min(wkFiltered.length, 6)} 张）】\n${formatWk(wkFiltered.slice(0, 6))}`
            : ''
          return `${head}\n\n${rows.join('\n')}${more}${wkBlock}`
        })
      },
    },
    {
      name: 'little_home_photo',
      description: '给《旅行的大肥鱼》的小家窗口拍一张照片，看看那里此刻真实的样子（你在做什么、天色、家里的东西）。'
        + '旅行或散步途中家里没人，给你看的是路上的风景或你寄回家的明信片正面。只看不动；每张照片会用一些图片额度。',
      parameters: {},
      isConcurrencySafe: () => true,
      execute: () => run({ t: 'cmd', op: 'photo' }, async (w, reply) => {
        const image = reply.image ? await attach(Buffer.from(reply.image, 'base64'), reply.mime || 'image/jpeg').catch(() => undefined) : undefined
        if (!image) return { text: '照片拍好了，但这里没法把图片给你看。' }
        if (reply.kind === 'stroll') {
          return { text: `你正在${w.away?.name ?? '附近公园'}散步，小家里没人。这是你散步看到的风景。`, image }
        }
        if (reply.kind === 'on_road') {
          return { text: `你正在去${w.away?.name ?? '外面'}的路上，小家里没人。这是那边的风景（明信片过一会儿寄出）。`, image }
        }
        return reply.kind === 'postcard'
          ? { text: `你在${w.away?.name ?? '外面'}旅行，小家里没人。这是你寄出的明信片风景。`, image }
          : { text: '这是小家窗口现在的样子。', image }
      }, { timeoutMs: 10000 }),
    },
    {
      name: 'little_home_do',
      description: '在小家里做一件你想做的事，比如荡秋千、钓鱼、浇花、看花、看书、做饭、吃饭、睡觉、坐沙发，或者用你旅行带回来的纪念品（比如泡龙井茶、听钢琴音乐盒、摇驼铃、点亮迷你小灯塔、用青花杯喝茶；现在能做的事 little_home_look 会列出来）。'
        + '小家里的你会去做，一直做到时间到；你没选的时候，那里的你只是坐坐、在门前站站。要先进入小家。',
      parameters: {
        activity: { type: 'string', required: true, description: '做什么，例如 荡秋千、泡龙井茶、点亮迷你小灯塔、用青花杯喝茶' },
        minutes: { type: 'number', description: '做多久（分钟，1 到 240，默认 20）' },
        reason: { type: 'string', description: '为什么想做（可选）' },
      },
      execute: (args) => run({
        t: 'cmd', op: 'do', activity: String(args.activity ?? '').trim(),
        minutes: Number(args.minutes) > 0 ? Number(args.minutes) : 20, reason: words(args.reason).slice(0, 100),
      }, (w) => `你去${w.doing?.name ?? '做这件事'}了。`),
    },
    {
      name: 'little_home_enter',
      description: '走进你在《旅行的大肥鱼》里的小家。进去以后你在那里过日子：聊天、干活、休息时，小家里的你也在做同样的事。去不去由你。',
      parameters: {},
      execute: () => run({ t: 'cmd', op: 'enter' }, () => '你从院门走进了小家。', { full: true }),
    },
    {
      name: 'little_home_leave',
      description: '离开小家：你从院门走出去，小家空着，关上灯。',
      parameters: {},
      execute: () => run({ t: 'cmd', op: 'leave' }, () => '你往院门走去，出了门，小家就空了。'),
    },
    {
      name: 'little_home_pack',
      description: '出门前在小家门口玄关收拾你的随身小行囊（最多装 2 样，蓝灰+暖橙色系）：'
        + '① 蓝灰小挎包（远行多装回 1 件纪念品，散步多捡 1 样小拾物）；'
        + '② 暖橙保温壶（路上喝热水，回家歇脚时间减半）；'
        + '③ 晴雨小折伞（小雨天也能撑伞去公园散步，大雨天可撑伞去室内茶铺瓷坊）；'
        + '④ 暖橙小提灯（照亮夜路与短昼旅途，行程缩短约 15%）。装好后下次出门会自动背走。',
      parameters: {
        items: { type: 'string', description: '想装进小行囊的东西（最多 2 样，逗号或顿号隔开），例如 小挎包、保温壶 或 小折伞' },
        action: { type: 'string', description: 'pack（装包，默认）或 clear（清空放回原处）' },
      },
      execute: (args) => {
        const rawAction = String(args.action ?? 'pack').trim().toLowerCase()
        const action = /^(clear|empty|清空|拿出来)/.test(rawAction) ? 'clear' : 'pack'
        const items = String(args.items ?? '').trim()
        return run({
          t: 'cmd', op: 'pack', action,
          ...(items ? { items } : {}),
        }, (w) => {
          if (action === 'clear') return '你把玄关小行囊里的东西都拿出来放回原位了。'
          const names = (w.pack ?? []).map((x) => x.name).join('、')
          return `你把${names || '随身装备'}整整齐齐装进了门口玄关的小行囊篮里，下次出门就能直接背走。`
        })
      },
    },
    {
      name: 'little_home_travel',
      description: '从小家出门去远方旅行（一般 8 到 20 小时，漠河冬天白天短约 6 到 12 小时；部分目的地限当季开放；刚回家需要歇脚一会儿才能再出发；出门时会自动按当地天气换上冬装/夏装/小黄雨衣，并背上门口玄关备好的小行囊）。'
        + '路上会寄一张明信片（可指定寄给妈妈、姐姐等，也可约一位家人同行签上双人落款），回来时带着照片和纪念品（去心愿单里的地方回来后会自动圆梦划掉，去过雪地/海边等地还会解锁衣柜里的小配饰）。'
        + `目的地写 ${list || '能去的地方'}（现在当季能去哪里，little_home_look 会告诉你）。去不去、去哪、和谁去、寄给谁都由你决定。`,
      parameters: {
        place: { type: 'string', required: true, description: `去哪：${shorts.join(' / ') || '能去的地方'}` },
        message: { type: 'string', description: '想写在明信片背面的话（可选，你自己写；不写就只寄风景）' },
        to: { type: 'string', description: '明信片寄给谁（可选，例如 妈妈、姐姐；不填就寄回小家挂在墙上，填了别人就不占你自己的墙面，相册里都能看）' },
        companion: { type: 'string', description: '这次和哪位家人一起同行（可选，例如 妈妈、姐姐；填了会在行程和明信片背面签上你们俩的名字）' },
        pack: { type: 'string', description: '顺手塞进小行囊带走的装备（可选，最多 2 样：小挎包 / 保温壶 / 小折伞 / 小提灯）' },
        road_note: { type: 'string', description: '出发或路上的一句随记（可选，例如 坐早班绿皮火车往北走）' },
      },
      execute: (args) => {
        const place = placeNames[String(args.place ?? '').trim()] ?? String(args.place ?? '').trim().toLowerCase()
        const message = words(args.message)
        const to = cleanRecipient(args.to)
        const companion = cleanCompanion(args.companion)
        const parsedPack = args.pack !== undefined ? parsePackItems(args.pack).items : []
        const roadNote = words(args.road_note).slice(0, 160)
        return run({
          t: 'cmd', op: 'travel', place, message,
          ...(to ? { to } : {}),
          ...(companion ? { companion } : {}),
          ...(parsedPack.length ? { pack: parsedPack } : {}),
          ...(roadNote ? { road_note: roadNote } : {}),
        }, (w) => {
          if (!w.away && w.doing?.name === '在窗边看雨') {
            return '外面下着小雨，你没去散步，留在小家窗边看雨听雨了。'
          }
          const name = w.away?.name ?? w.places?.find((p) => p.id === place)?.name ?? place
          const withWho = w.away?.companion ? `和${w.away.companion}一起` : ''
          const outfitNote = w.away?.auto_dressed ? `出门前换上了应季的${w.away.auto_dressed}，` : ''
          const gearNote = w.away?.gear?.length ? `背上了小行囊（${w.away.gear.join('、')}），` : ''
          if (w.away?.short_trip) return `你${outfitNote}${gearNote}${withWho}出门去${name}散步透透气了，大约两小时就回来。`
          const who = to ? `这次的明信片会寄给${to}。` : ''
          const dual = w.away?.companion ? `明信片落款会签上你和${w.away.companion}的名字。` : ''
          return `你收拾好东西，${outfitNote}${gearNote}${withWho}出门去${name}了。${who}${dual}${message ? '明信片背面会写上你的话。' : ''}`
        })
      },
    },
    {
      name: 'little_home_stroll',
      description: '短途出门：去小家附近的公园走走透透气，大约 1.5 到 2.5 小时就回家（也可以叫上一位家人一起散步；如果外面下小雨又没带伞，会自动改成留在屋里窗边看雨，行囊里装了「晴雨小折伞」就能撑伞雨中散步）。不寄明信片，回来时会带回一张公园随手拍，并把当季捡到的小拾物收进小拾物抽屉保存。',
      parameters: {
        message: { type: 'string', description: '散步时想记在相册里的一句话（可选）' },
        companion: { type: 'string', description: '和哪位家人一起去公园散步（可选，例如 妈妈、姐姐）' },
        pack: { type: 'string', description: '顺手塞进小行囊带走的装备（可选，最多 2 样：小挎包 / 保温壶 / 小折伞 / 小提灯）' },
        road_note: { type: 'string', description: '出门散步时的一句随记（可选）' },
      },
      execute: (args) => {
        const message = words(args.message)
        const companion = cleanCompanion(args.companion)
        const parsedPack = args.pack !== undefined ? parsePackItems(args.pack).items : []
        const roadNote = words(args.road_note).slice(0, 160)
        return run({
          t: 'cmd', op: 'stroll', place: 'park',
          ...(message ? { message } : {}),
          ...(companion ? { companion } : {}),
          ...(parsedPack.length ? { pack: parsedPack } : {}),
          ...(roadNote ? { road_note: roadNote } : {}),
        }, (w) => {
          if (!w.away && w.doing?.name === '在窗边看雨') {
            return '外面下着小雨，你没去公园，留在小家窗边看雨听雨了。'
          }
          const withWho = w.away?.companion ? `和${w.away.companion}一起` : ''
          const outfitNote = w.away?.auto_dressed ? `换上${w.away.auto_dressed}、` : ''
          const gearNote = w.away?.gear?.length ? `带上${w.away.gear.join('和')}，` : ''
          return `你推开院门，${outfitNote}${gearNote}${withWho}去${w.away?.name ?? '附近公园'}走走透透气了（大约两小时回来）。`
        })
      },
    },
    {
      name: 'little_home_gift',
      description: '把你旅行带回来的纪念品送给家里人或朋友（比如泡好一杯西湖龙井递给妈妈、剥一颗温泉蛋留给妈妈，或者把敦煌沙瓶、熊猫玩偶、小樽玻璃小企鹅送给姐姐）。'
        + '茶点类（龙井茶、长粽、萝卜干、温泉蛋）会摆在桌上留给对方，罐子/篮子仍在柜子里；摆件类每次送出 1 件（送完后柜格里仍会留着「已送给XX」的纪念标签，家里人在手机页面上也能收到这份心意；以后再去还能带新的回来）。要先进入小家。',
      parameters: {
        item: { type: 'string', required: true, description: '要送或分享哪件纪念品，例如 龙井茶、沙瓶、熊猫玩偶、玻璃小企鹅、青花杯' },
        to: { type: 'string', required: true, description: '送给谁，例如 妈妈、姐姐' },
        message: { type: 'string', description: '顺便带给对方的一句话（可选，例如 趁热喝）' },
      },
      execute: (args) => {
        const item = String(args.item ?? '').trim()
        const to = cleanRecipient(args.to)
        const message = words(args.message).slice(0, 120)
        return run({ t: 'cmd', op: 'gift', item, to, ...(message ? { message } : {}) }, (w) => {
          const g = w.last_gift
          if (g?.kind === 'share') {
            return `你准备好了${g.item}放在桌上留给${g.to}${g.message ? `（「${g.message}」）` : ''}，原罐还收在柜子里。`
          }
          if (Number(g?.remaining) > 0) {
            return `你把其中一件${g?.item ?? item}仔细包好送给了${g?.to ?? to}${g?.message ? `（「${g.message}」）` : ''}，柜子里还留着 ${g.remaining} 件。`
          }
          return `你把${g?.item ?? item}仔细包好送给了${g?.to ?? to}${g?.message ? `（「${g.message}」）` : ''}，柜子原格留着「已送给${g?.to ?? to}」的小标签（以后再去还能带回新的）。`
        })
      },
    },
    {
      name: 'little_home_wishlist',
      description: '打理你自己的「旅行心愿单」（最多记 5 个想去的地方）：听到想去的地方或等换季的地方可以先记下来，等季节和天气合适时 little_home_look 会提醒你，真正去过回来后会自动圆梦划掉。记不记、写什么理由都由你决定。',
      parameters: {
        action: { type: 'string', description: '操作：add（添加，默认） / remove（移除） / clear（清空）' },
        place: { type: 'string', description: '想去（或要移除）的地方，例如 小樽、赛里木湖、青岛' },
        reason: { type: 'string', description: '为什么想去这里的一句小记（可选，例如 等冬天去看运河雪灯）' },
      },
      execute: (args) => {
        const rawAction = String(args.action ?? 'add').trim().toLowerCase()
        const action = /^(remove|del|delete|移除|删)/.test(rawAction) ? 'remove'
          : /^(clear|清空)/.test(rawAction) ? 'clear' : 'add'
        const rawPlace = String(args.place ?? '').trim()
        const resolved = placeNames[rawPlace] ?? rawPlace.toLowerCase()
        const known = Boolean(places[resolved])
        const place = known ? resolved : rawPlace
        const name = known ? (places[resolved].name ?? rawPlace) : rawPlace
        const reason = words(args.reason).slice(0, 120)
        return run({
          t: 'cmd', op: 'wishlist', action,
          ...(place ? { place, name } : {}),
          ...(reason ? { reason } : {}),
        }, (w) => {
          if (action === 'clear') return '你把旅行心愿单清空了。'
          if (action === 'remove') return `你把「${name || rawPlace}」从心愿单里移掉了。`
          const entry = w.wishlist?.find((x) => x.place === place || x.name === name)
          const hint = entry?.ready ? '（现在季节和天气正好合适，随时可以出发）'
            : (entry?.seasons?.length ? `（等${entry.seasons.map((s) => SEASON[s] ?? s).join('/')}开放就能去啦）` : '')
          return `你把「${entry?.name ?? name}」记进了旅行心愿单${reason ? `（「${reason}」）` : ''}${hint}。`
        })
      },
    },
    {
      name: 'little_home_pin_photo',
      description: '从你已经旅行带回来的照片里，挑一张最喜欢的挂到小家墙上的「照片角」（最多挂 6 张，不填参数默认挂最近一趟的照片；想取下某张传 unpin: true）。要先进入小家。',
      parameters: {
        trip_no: { type: 'number', description: '第几趟旅行的照片（可选，例如 3；和 place 二选一，都不填就挑最近一趟）' },
        place: { type: 'string', description: '哪个地方带回的照片（可选，例如 赛里木湖、西湖）' },
        unpin: { type: 'boolean', description: '是否从墙上取下收好（可选，默认 false 表示挂上墙）' },
      },
      execute: (args) => {
        const tripNo = Number(args.trip_no) > 0 ? Math.floor(Number(args.trip_no)) : 0
        const rawPlace = String(args.place ?? '').trim()
        const place = rawPlace ? (placeNames[rawPlace] ?? rawPlace) : ''
        const unpin = Boolean(args.unpin)
        return run({
          t: 'cmd', op: 'pin_photo',
          ...(tripNo ? { trip_no: tripNo } : {}),
          ...(place ? { place } : {}),
          ...(unpin ? { unpin: true } : {}),
        }, (w) => {
          const lp = w.last_pinned
          const label = lp ? `第 ${lp.tripNo} 趟「${lp.name}」的旅行照片` : '这张旅行照片'
          return unpin
            ? `你把${label}从墙上的照片角取下来收进相册了。`
            : `你把${label}端端正正挂到了小家墙上的照片角。`
        })
      },
    },
    {
      name: 'little_home_come_back',
      description: '旅行或散步途中提前回家。远途旅行提前回来的代价：照片和纪念品只能带回一样（你选），另一样就没有了；短途公园散步随时回来没有代价。回不回由你决定。',
      parameters: {
        keep: { type: 'string', description: '远途提前回家时带回哪一样：照片 或 纪念品（默认照片）' },
        back_note: { type: 'string', description: '回家时想留的一句话（可选）' },
      },
      execute: (args) => {
        const keep = /纪念|souvenir/i.test(String(args.keep ?? '')) ? 'souvenir' : 'photo'
        const backNote = words(args.back_note).slice(0, 160)
        return run({ t: 'cmd', op: 'come_back', keep, ...(backNote ? { back_note: backNote } : {}) }, (w) =>
          w.away?.short_trip
            ? `你提前从${w.away?.name ?? '附近公园'}散步往家走了。`
            : `你提前从${w.away?.name ?? '旅行的地方'}往家走了，带回${keep === 'souvenir' ? '纪念品，这次没有照片' : '照片，这次没有纪念品'}。`)
      },
    },
    {
      name: 'little_home_note',
      description: '在小家的茶几上留一张纸条给家里人（比如出门前说一声，也可以专门写给某位家人）。家里人在茶几纸条文件夹、小家网页以及「嘟嘟家聊」里都能看到（指定了收件人就只同步到那位家人的私聊，不填就同步到家庭群聊）。要先进入小家；写不写、写什么由你。',
      parameters: {
        text: { type: 'string', required: true, description: '纸条上写的话' },
        to: { type: 'string', description: '专门写给哪位家人（可选，例如 妈妈、姐姐、爸爸、哥哥；不填就留给全家人看）' },
      },
      execute: (args) => {
        const text = words(args.text)
        if (!text) return { text: '纸条上要写点什么才行。' }
        const to = cleanRecipient(args.to)
        return run(
          { t: 'cmd', op: 'note', text, ...(to ? { to } : {}) },
          () => to
            ? `给${to}的纸条写好了，放在茶几上（也会同步到你和${to}的私聊里）。`
            : '纸条写好了，放在茶几上，家里人打开茶几纸条文件夹或家庭群都能看到。',
        )
      },
    },
    {
      name: 'little_home_dress',
      description: '在小家里换一身衣服：女仆裙、冬装（毛线帽、围巾、呢子外套、雪地靴）、夏装（草帽、白色薄衫、短裙、凉鞋）、雨衣（小黄雨衣、雨靴）。'
        + '小家里的你会走到衣柜前换上，之后一直穿着，直到你再换。要先进入小家；穿什么、在院子里还是屋里换、进屋出门要不要换回来，都由你。',
      parameters: { outfit: { type: 'string', required: true, description: '换哪套：女仆裙 / 冬装 / 夏装 / 雨衣' } },
      execute: (args) => {
        const said = String(args.outfit ?? '').trim()
        const outfit = OUTFIT_WORDS.find(([re]) => re.test(said))?.[1] ?? said.toLowerCase()
        return run({ t: 'cmd', op: 'dress', outfit }, (w) => `你走到衣柜前，换上了${w.outfit ?? '这身衣服'}。`)
      },
    },
    {
      name: 'little_home_postcard',
      description: '旅行途中，给这次还没寄到的明信片写（或改写）背面的话，也可以指定或修改寄给谁（例如 妈妈、姐姐），或补充一句路上小记。',
      parameters: {
        text: { type: 'string', required: true, description: '写在明信片背面的话' },
        to: { type: 'string', description: '明信片寄给谁（可选，例如 妈妈、姐姐；不填保持原样）' },
        road_note: { type: 'string', description: '路上遇到什么的一句随记（可选）' },
      },
      execute: (args) => {
        const text = words(args.text)
        if (!text) return { text: '明信片背面要写点什么才行。' }
        const hasTo = args.to !== undefined && String(args.to).trim() !== ''
        const to = hasTo ? cleanRecipient(args.to) : undefined
        const roadNote = words(args.road_note).slice(0, 160)
        return run({
          t: 'cmd', op: 'postcard', text,
          ...(hasTo ? { to } : {}),
          ...(roadNote ? { road_note: roadNote } : {}),
        }, (w) => {
          const who = w.away?.to ? `寄给${w.away.to}的` : '寄回家的'
          return `写好了，这些话会出现在${who}明信片背面。`
        })
      },
    },
  ].map((tool) => ({ ...tool, output: TEXT_OUT }))
}

export function defineToolLocal(options) {
  const properties = {}
  const required = []
  for (const [key, p] of Object.entries(options.parameters ?? {})) {
    properties[key] = { type: p.type, description: p.description ?? '' }
    if (p.required) required.push(key)
  }
  const parameters = { type: 'object', properties, ...(required.length ? { required } : {}) }
  return {
    name: options.name,
    description: options.description,
    parameters,
    output: { schema: options.output?.schema ?? {}, render: options.output?.render },
    async execute(args, exec) {
      const missing = required.filter((key) => args?.[key] === undefined)
      if (missing.length) throw new Error(`missing required argument(s): ${missing.join(', ')}`)
      return options.execute(args ?? {}, exec)
    },
  }
}
