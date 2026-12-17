// The little home's record and rules, kept by the plugin (补充条款四·修订二): whether she is in, her trips and
// short park strolls (with optional family companion), postcards (with family replies), souvenirs (merged with counts
// and cabinet slot memory after gifting), pinned favorite travel photos, her own travel wishlist, homecoming rest
// cooldown, weather-aware trip rules, 10/20-trip milestones, small park finds in her drawer, deterministic daily
// weather, gifts given to family/friends, the magazine on the table, what she chose to do, and coffee-table notes.
// Only facts are kept, in <dataDir>/home.json; the notes folder is the only other place read or written.
import fs from 'node:fs'
import path from 'node:path'
import { Notes, dayText } from './notes.js'
import { WorldKeepsakes } from './world_keepsakes.js'

const HOURS = [8, 20]
const SHORT_HOURS = [1.5, 2.5]
const FILE = 'home.json'
export const MAX_WISHLIST = 5
export const MAX_PINNED_PHOTOS = 6
export const MAX_PACK = 2
// trips: [{tripNo, place, left, back, postcard_at, short_trip?, companion?, gear?, outfit?, autoDressed?, message, to?, season?, weather, roadNote?, backNote?, reply?, postcard, home, photo, photoPinned?, souvenir, bonusSouvenir?, bonusGiftedTo?, find?, bonusFind?, gifted?, early?, wishFulfilled?}]
// drawer: [{name, place, at, tripNo}]
// gifts: [{place, item, to, message, at, kind: 'share' | 'keepsake', tripNo?, remaining?}]
// wishlist: [{place, name, reason, addedAt}]
// pack: ['satchel' | 'flask' | 'umbrella' | 'lantern'] (up to 2 items packed in the hallway basket before a trip)
const EMPTY = () => ({
  trips: [], drawer: [], gifts: [], wishlist: [], pack: [], table_gift: null, stoveWarm: null,
  last_return: null, afterglowUntil: 0, rainyStrollAt: 0, weatherNote: null, last_wish_fulfilled: null,
  todayWeather: '', todayWeatherDate: '', outfitManualDate: '',
  magazine: '', magazine_new: false, unseen: 0, inside: false,
  notes_read: {}, note_left: 0, chosen: null, activities: [], wall_slots: null, outfit: 'maid',
})
export const OUTFITS = { maid: '女仆裙', winter: '冬装', summer: '夏装', rain: '雨衣' }

// 4 hallway pack items (blue-grey + warm-orange palette, suggested by Dafeiyu herself).
export const PACK_ITEMS = Object.freeze({
  satchel: {
    id: 'satchel',
    name: '蓝灰小挎包',
    short: '小挎包',
    aliases: ['蓝灰小挎包', '小挎包', '挎包', '斜挎包', '背包', '包'],
    effect: '远行多装回 1 件纪念品，公园散步多捡 1 样小拾物',
  },
  flask: {
    id: 'flask',
    name: '暖橙保温壶',
    short: '保温壶',
    aliases: ['暖橙保温壶', '保温壶', '水壶', '暖水壶', '热水壶', '保温杯', '壶'],
    effect: '路上随时喝口热水，回家歇脚时间减半',
  },
  umbrella: {
    id: 'umbrella',
    name: '晴雨小折伞',
    short: '小折伞',
    aliases: ['晴雨小折伞', '小折伞', '折伞', '雨伞', '晴雨伞', '小伞', '伞'],
    effect: '小雨天也能撑伞去公园雨中散步，大雨天可撑伞去室内工坊茶铺',
  },
  lantern: {
    id: 'lantern',
    name: '暖橙小提灯',
    short: '小提灯',
    aliases: ['暖橙小提灯', '小提灯', '提灯', '小灯笼', '夜路灯', '小灯', '灯'],
    effect: '照亮傍晚与短昼夜路，旅途耗时缩短约 15%',
  },
})

export const PARK_BONUS_FINDS = Object.freeze({
  spring: '双瓣早樱干花',
  summer: '圆润溪水小石子',
  autumn: '红枫叶小标本',
  winter: '挂霜翠柏小枝',
})

// 4 travel-unlocked wardrobe accessories (blue-grey + warm-orange palette; unlocked once she visits matching places).
export const WARDROBE_UNLOCKS = Object.freeze([
  {
    id: 'snow_boots',
    name: '蓝灰围巾与雪地靴',
    short: '围巾雪地靴',
    places: ['xuexiang', 'harbin', 'changbaishan', 'mohe', 'otaru', 'altay'],
    winterPlaces: ['sailimu', 'huangshan', 'beijing', 'xian', 'lhasa', 'kyoto', 'luoyang'],
    hint: '去过雪地后解锁，冬日踩雪暖和防滑',
  },
  {
    id: 'sea_hat',
    name: '海风暖橙飘带草帽',
    short: '海风草帽',
    places: ['xiamen', 'qingdao', 'huaniaodao', 'sanya'],
    winterPlaces: [],
    hint: '去过海边或海岛后解锁，海风吹不跑',
  },
  {
    id: 'rain_charm',
    name: '江南青竹晴雨扣',
    short: '青竹晴雨扣',
    places: ['hangzhou', 'suzhou', 'guilin', 'suichang', 'jingdezhen', 'xianghu', 'chongqing', 'kyoto'],
    winterPlaces: [],
    hint: '去过江南水乡或茶瓷工坊后解锁，雨天收伞利落',
  },
  {
    id: 'wind_cape',
    name: '远方暖橙防风披肩扣',
    short: '防风披肩扣',
    places: ['dunhuang', 'xian', 'dali', 'sailimu', 'huangshan', 'lhasa', 'luoyang'],
    winterPlaces: [],
    hint: '去过大漠高原或古城山岳后解锁，早晚挡风保暖',
  },
])

export function parsePackItems(raw) {
  const tokens = Array.isArray(raw)
    ? raw.map((x) => String(x ?? '').trim()).filter(Boolean)
    : String(raw ?? '')
      .split(/[,，、;；\s+和与及]+/)
      .map((x) => x.trim())
      .filter(Boolean)
  const picked = []
  const unknown = []
  for (const tok of tokens) {
    const low = tok.toLowerCase()
    let hit = PACK_ITEMS[low]?.id || ''
    if (!hit) {
      for (const item of Object.values(PACK_ITEMS)) {
        if (item.aliases.some((al) => tok === al || tok.includes(al) || al.includes(tok))) {
          hit = item.id
          break
        }
      }
    }
    if (!hit) {
      unknown.push(tok)
      continue
    }
    if (!picked.includes(hit) && picked.length < MAX_PACK) picked.push(hit)
  }
  return { items: picked, unknown, overflow: tokens.length > MAX_PACK && picked.length === MAX_PACK }
}

export function recommendedOutfitFor({ place = '', weather = '', season = '', homeWeather = '' } = {}) {
  if (place === 'sanya') {
    return ['rain', 'storm'].includes(weather) ? 'rain' : 'summer'
  }
  if (['snow', 'blizzard', 'aurora'].includes(weather) || ['snow', 'blizzard'].includes(homeWeather)) {
    return 'winter'
  }
  if (['rain', 'storm'].includes(weather) || ['rain', 'storm'].includes(homeWeather)) {
    return 'rain'
  }
  if (season === 'winter') return 'winter'
  if (season === 'summer' && ['qingdao', 'xiamen', 'huaniaodao', 'sanya', 'dali', 'park', 'hangzhou', 'suzhou'].includes(place)) {
    return 'summer'
  }
  if (season === 'summer' && weather === 'clear') return 'summer'
  return ''
}
const DRESS = '换衣服'
const SEASONS = ['winter', 'winter', 'spring', 'spring', 'spring', 'summer', 'summer', 'summer', 'autumn', 'autumn', 'autumn', 'winter']

export const DAILY_WEATHER_META = {
  clear: { name: '晴', severe: false, hint: '阳光干干净净地照进院子，适合出门走走' },
  cloudy: { name: '阴', severe: false, hint: '云层厚厚的，风不急不躁，屋里屋外都安静' },
  rain: { name: '小雨', severe: false, hint: '院子里落着细雨，出门记得换雨衣，窝在屋里听雨或去室内工坊也很舒服' },
  snow: { name: '小雪', severe: false, hint: '窗外飘着细雪，出门记得穿暖冬装，屋里泡杯热茶正好' },
  storm: { name: '大雨', severe: true, hint: '外面下着瓢泼大雨，今天不适合出门远行，留在屋里听雨泡茶最安心' },
  blizzard: { name: '大雪', severe: true, hint: '窗外刮着大风雪，今天不适合出门，窝在暖融融的屋里最好' },
}

const DAILY_WEATHER_ODDS = {
  spring: [['clear', 45], ['cloudy', 25], ['rain', 23], ['storm', 7]],
  summer: [['clear', 52], ['cloudy', 15], ['rain', 25], ['storm', 8]],
  autumn: [['clear', 50], ['cloudy', 30], ['rain', 16], ['storm', 4]],
  winter: [['clear', 42], ['cloudy', 28], ['snow', 18], ['rain', 4], ['blizzard', 8]],
}

const SOLAR_SPECIAL_DAYS = {
  '01-01': { name: '元旦', kind: 'newyear', food: '红枣暖甜茶', note: '新年的第一天，门廊挂起红灯笼，窗上贴着红窗花，连风里都带着崭新的喜气' },
  '01-02': { name: '元旦假期', kind: 'newyear', food: '红枣暖甜茶', note: '新年的头几天，门廊红灯笼还暖融融地亮着' },
  '01-03': { name: '元旦假期', kind: 'newyear', food: '红枣暖甜茶', note: '新年的头几天，屋里暖洋洋地泡着热果茶' },
  '11-09': { name: '小家纪念日', kind: 'anniversary', food: '桂花小茶点', note: '小家安顿下来的纪念日，院子里的灯格外暖' },
  '12-21': { name: '冬至', kind: 'dongzhi', food: '桂花甜汤圆与热饺子', note: '冬至大如年，门廊挂起暖红灯笼，屋里煮汤圆和水饺的热气把窗玻璃蒙白了一层' },
  '12-22': { name: '冬至', kind: 'dongzhi', food: '桂花甜汤圆与热饺子', note: '冬至夜最长，最适合早早回屋暖手喝热汤、吃碗热汤圆或水饺' },
  '12-24': { name: '岁末暖夜', kind: 'winter_warm', food: '肉桂热苹果茶', note: '岁末冬夜长，院子亮着暖灯，屋里捧杯热果茶格外安稳' },
  '12-25': { name: '冬日暖灯节', kind: 'winter_warm', food: '肉桂热苹果茶', note: '冬日暖灯亮晶晶的，窗内暖烘烘的像裹着小毯子' },
  '12-31': { name: '跨年夜', kind: 'newyear', food: '守岁热果茶', note: '一年的最后一天，门廊挂起红灯笼，屋里亮着暖灯等新一年敲门' },
}

const LUNAR_SPECIAL_DAYS = {
  '2026-01-26': { name: '腊八节', kind: 'laba', food: '热乎乎的腊八粥', note: '过了腊八就是年，厨房小锅里咕嘟咕嘟熬着香甜的腊八粥' },
  '2026-02-10': { name: '小年', kind: 'xiaonian', food: '灶糖与热饺子', note: '小年擦亮玻璃贴上红窗花，屋里干干净净迎新年' },
  '2026-02-11': { name: '小年', kind: 'xiaonian', food: '灶糖与热饺子', note: '小年添喜气，门廊挂起红灯笼，年味一天比一天浓' },
  '2026-02-16': { name: '除夕', kind: 'chuxi', food: '热腾腾的年夜饺子', note: '除夕守岁夜，门廊红灯笼和屋里红窗花映得暖融融的，桌上摆好了热饺子' },
  '2026-02-17': { name: '春节', kind: 'spring_festival', food: '热腾腾的新春水饺', note: '大年初一，街巷和小家门廊挂满红灯笼，到处都是拜年的热闹劲儿' },
  '2026-02-18': { name: '大年初二', kind: 'spring_festival', food: '新春甜点与热茶', note: '新春假期里，红灯笼与窗花喜气洋洋，屋里茶香不断' },
  '2026-02-19': { name: '大年初三', kind: 'spring_festival', food: '新春甜点与热茶', note: '年初三适合睡个懒觉，在暖融融的小家里慢悠悠过年' },
  '2026-02-20': { name: '大年初四', kind: 'spring_festival', food: '热腾腾的新春水饺', note: '灶台升起暖白水汽，屋里热热闹闹迎新春' },
  '2026-02-21': { name: '大年初五', kind: 'spring_festival', food: '金元宝水饺', note: '破五吃饺子，门廊的红灯笼把院子照得格外精神' },
  '2026-03-03': { name: '元宵节', kind: 'yuanxiao', food: '黑芝麻甜汤圆', note: '元宵花灯亮成一片暖海，屋里煮着软糯香甜的热汤圆' },
  '2026-06-19': { name: '端午节', kind: 'duanwu', food: '清香竹叶粽', note: '门边挂起清香的艾草，风里飘着竹叶粽子香' },
  '2026-09-25': { name: '中秋节', kind: 'zhongqiu', food: '小月饼与桂花茶', note: '今晚的月亮又大又圆，桂花香混着月光洒满院子' },
  '2027-01-15': { name: '腊八节', kind: 'laba', food: '热乎乎的腊八粥', note: '过了腊八就是年，厨房小锅里咕嘟咕嘟熬着香甜的腊八粥' },
  '2027-01-30': { name: '小年', kind: 'xiaonian', food: '灶糖与热饺子', note: '小年擦亮玻璃贴上红窗花，屋里干干净净迎新年' },
  '2027-01-31': { name: '小年', kind: 'xiaonian', food: '灶糖与热饺子', note: '小年添喜气，门廊挂起红灯笼，年味一天比一天浓' },
  '2027-02-05': { name: '除夕', kind: 'chuxi', food: '热腾腾的年夜饺子', note: '除夕守岁夜，门廊红灯笼和屋里红窗花映得暖融融的，桌上摆好了热饺子' },
  '2027-02-06': { name: '春节', kind: 'spring_festival', food: '热腾腾的新春水饺', note: '大年初一，街巷和小家门廊挂满红灯笼，到处都是拜年的热闹劲儿' },
  '2027-02-07': { name: '大年初二', kind: 'spring_festival', food: '新春甜点与热茶', note: '新春假期里，红灯笼与窗花喜气洋洋，屋里茶香不断' },
  '2027-02-08': { name: '大年初三', kind: 'spring_festival', food: '新春甜点与热茶', note: '年初三适合睡个懒觉，在暖融融的小家里慢悠悠过年' },
  '2027-02-09': { name: '大年初四', kind: 'spring_festival', food: '热腾腾的新春水饺', note: '灶台升起暖白水汽，屋里热热闹闹迎新春' },
  '2027-02-10': { name: '大年初五', kind: 'spring_festival', food: '金元宝水饺', note: '破五吃饺子，门廊的红灯笼把院子照得格外精神' },
  '2027-02-20': { name: '元宵节', kind: 'yuanxiao', food: '黑芝麻甜汤圆', note: '元宵花灯亮成一片暖海，屋里煮着软糯香甜的热汤圆' },
  '2027-06-09': { name: '端午节', kind: 'duanwu', food: '清香竹叶粽', note: '门边挂起清香的艾草，风里飘着竹叶粽子香' },
  '2027-09-15': { name: '中秋节', kind: 'zhongqiu', food: '小月饼与桂花茶', note: '今晚的月亮又大又圆，桂花香混着月光洒满院子' },
  '2028-01-04': { name: '腊八节', kind: 'laba', food: '热乎乎的腊八粥', note: '过了腊八就是年，厨房小锅里咕嘟咕嘟熬着香甜的腊八粥' },
  '2028-01-19': { name: '小年', kind: 'xiaonian', food: '灶糖与热饺子', note: '小年擦亮玻璃贴上红窗花，屋里干干净净迎新年' },
  '2028-01-20': { name: '小年', kind: 'xiaonian', food: '灶糖与热饺子', note: '小年添喜气，门廊挂起红灯笼，年味一天比一天浓' },
  '2028-01-25': { name: '除夕', kind: 'chuxi', food: '热腾腾的年夜饺子', note: '除夕守岁夜，门廊红灯笼和屋里红窗花映得暖融融的，桌上摆好了热饺子' },
  '2028-01-26': { name: '春节', kind: 'spring_festival', food: '热腾腾的新春水饺', note: '大年初一，街巷和小家门廊挂满红灯笼，到处都是拜年的热闹劲儿' },
  '2028-01-27': { name: '大年初二', kind: 'spring_festival', food: '新春甜点与热茶', note: '新春假期里，红灯笼与窗花喜气洋洋，屋里茶香不断' },
  '2028-01-28': { name: '大年初三', kind: 'spring_festival', food: '新春甜点与热茶', note: '年初三适合睡个懒觉，在暖融融的小家里慢悠悠过年' },
  '2028-01-29': { name: '大年初四', kind: 'spring_festival', food: '热腾腾的新春水饺', note: '灶台升起暖白水汽，屋里热热闹闹迎新春' },
  '2028-01-30': { name: '大年初五', kind: 'spring_festival', food: '金元宝水饺', note: '破五吃饺子，门廊的红灯笼把院子照得格外精神' },
  '2028-02-09': { name: '元宵节', kind: 'yuanxiao', food: '黑芝麻甜汤圆', note: '元宵花灯亮成一片暖海，屋里煮着软糯香甜的热汤圆' },
  '2028-05-28': { name: '端午节', kind: 'duanwu', food: '清香竹叶粽', note: '门边挂起清香的艾草，风里飘着竹叶粽子香' },
  '2028-10-03': { name: '中秋节', kind: 'zhongqiu', food: '小月饼与桂花茶', note: '今晚的月亮又大又圆，桂花香混着月光洒满院子' },
}

// Seasonal opening restrictions for strongly seasonal destinations.
export const PLACE_SEASONS = {
  harbin: ['winter'],
  changbaishan: ['winter'],
  mohe: ['winter'],
  otaru: ['winter'],
  altay: ['winter'],
  qingdao: ['summer'],
}

// Warm indoor / sheltered craft & teahouse destinations especially cozy on rainy days.
export const INDOOR_PLACES = new Set(['jingdezhen', 'chengdu'])

export function isIndoorPlace(placeId, placeObj = {}) {
  return Boolean(placeObj?.indoor || INDOOR_PLACES.has(placeId))
}

// Custom trip hour ranges (e.g. nearby park stroll 1.5–2.5h; Mohe short winter day 6–12h).
export const PLACE_HOURS = {
  park: SHORT_HOURS,
  mohe: [6, 12],
}

export const PARK_FINDS = {
  spring: '樱花花瓣',
  summer: '四叶草',
  autumn: '银杏叶书签',
  winter: '小松果',
}

// Tea / snack souvenirs whose jar/basket stays on the cabinet while a fresh serving is set on the table for someone.
export const SHARE_ITEMS = {
  hangzhou: { item: '刚泡好的西湖龙井', doName: '泡龙井茶', keys: ['西湖龙井', '龙井茶', '龙井', '泡茶', '绿茶'] },
  suichang: { item: '剥好的遂昌长粽', doName: '尝遂昌长粽', keys: ['遂昌长粽', '长粽', '粽子'] },
  xianghu: { item: '一碟萧山萝卜干', doName: '尝萧山萝卜干', keys: ['萧山萝卜干', '萝卜干'] },
  changbaishan: { item: '剥好的长白山温泉蛋', doName: '剥长白山温泉蛋', keys: ['温泉鸡蛋小竹篮', '温泉鸡蛋', '温泉蛋', '鸡蛋'] },
}

const SOUVENIR_ALIASES = {
  龙井: 'hangzhou', 龙井茶: 'hangzhou', 茶叶: 'hangzhou',
  团扇: 'suzhou', 丝绸团扇: 'suzhou', 扇子: 'suzhou',
  盆景: 'huangshan', 迎客松: 'huangshan',
  八音盒: 'xiamen', 音乐盒: 'xiamen', 钢琴八音盒: 'xiamen',
  雪屋: 'xuexiang', 小木屋: 'xuexiang',
  水晶球: 'shanghai', 东方明珠: 'shanghai',
  长粽: 'suichang', 粽子: 'suichang',
  萝卜干: 'xianghu',
  兔爷: 'beijing', 兔儿爷: 'beijing',
  陶马: 'xian', 小陶马: 'xian', 唐三彩: 'xian',
  鹅卵石: 'guilin', 石头: 'guilin',
  扎染: 'dali', 扎染布: 'dali', 扎染挂布: 'dali',
  熊猫: 'chengdu', 熊猫玩偶: 'chengdu',
  沙瓶: 'dunhuang', 沙子小瓶: 'dunhuang', 驼铃: 'dunhuang',
  冰灯: 'harbin', 冰灯城堡: 'harbin',
  温泉蛋: 'changbaishan', 温泉鸡蛋: 'changbaishan',
  极光球: 'mohe', 极光水晶球: 'mohe',
  风铃: 'qingdao', 海螺: 'qingdao', 海螺风铃: 'qingdao',
  小天鹅: 'sailimu', 天鹅: 'sailimu', 天鹅木雕: 'sailimu', 小天鹅木雕: 'sailimu',
  小灯塔: 'huaniaodao', 灯塔: 'huaniaodao', 灯塔摆件: 'huaniaodao', 迷你小灯塔: 'huaniaodao',
  小企鹅: 'otaru', 玻璃企鹅: 'otaru', 玻璃小企鹅: 'otaru', 小樽玻璃: 'otaru',
  青花杯: 'jingdezhen', 青花小茶杯: 'jingdezhen', 青花瓷杯: 'jingdezhen', 小茶杯: 'jingdezhen',
  小牦牛: 'lhasa', 牦牛: 'lhasa', 彩绘牦牛: 'lhasa', 彩绘小牦牛: 'lhasa',
  小铜锅: 'chongqing', 铜锅: 'chongqing', 鸳鸯锅: 'chongqing', 小火锅: 'chongqing', 迷你鸳鸯小铜锅: 'chongqing',
  小海豚: 'sanya', 海豚: 'sanya', 椰壳海豚: 'sanya', 椰壳小海豚: 'sanya',
  不倒翁: 'kyoto', 达摩: 'kyoto', 红叶不倒翁: 'kyoto', 京都红叶不倒翁: 'kyoto',
  小雪橇: 'altay', 雪橇: 'altay', 木雪橇: 'altay', 白桦木小雪橇: 'altay',
  小宫灯: 'luoyang', 宫灯: 'luoyang', 牡丹灯: 'luoyang', 牡丹宫灯: 'luoyang', 牡丹小宫灯: 'luoyang', 洛阳牡丹小宫灯: 'luoyang',
}

// Printed scenic footer on a postcard back (place + season), distinct from her own handwritten message.
export const SCENIC_NOTES = {
  hangzhou: {
    spring: '苏堤的柳丝刚蘸到水，风里都是软的',
    summer: '荷叶挨着荷叶，阵雨过时翻起一片白背',
    autumn: '晚风里有桂花味，雷峰塔的影子拉得很长',
    winter: '断桥边的残荷立在冷水里，湖面格外安静',
  },
  suzhou: {
    spring: '月洞门外的细雨，把青石板洗得发亮',
    summer: '芭蕉叶大得能遮阴，夏雨打在池面上全是圆圈',
    autumn: '白墙角落下几片黄叶，水面上一点风也没有',
    winter: '花窗格子里漏进一点冬阳，细雪落在青瓦上',
  },
  huangshan: {
    spring: '山缝里开了小野花，云海从脚底下漫上来',
    summer: '松针上挂着雨珠，山顶的风比山下凉快得多',
    autumn: '日出把云海染成橘红色，松影落在石头上',
    winter: '迎客松的针叶裹着白霜，踩雪声传得很远',
  },
  xiamen: {
    spring: '海风潮乎乎的，老院子墙头垂下一串花',
    summer: '白浪一层层拍在礁石上，阳光晒得石头暖洋洋',
    autumn: '傍晚的海风不燥了，巷子里飘来一段钢琴声',
    winter: '南方的冬天海还是蓝的，浪花漫过脚边的沙',
  },
  xuexiang: {
    spring: '林子刚返青，木屋檐角滴着春雨，空气凉丝丝的',
    summer: '夏天木屋收起了厚雪，绿林间落着清爽的山雨',
    autumn: '松林先黄了一层，木屋烟囱早早升起了白烟',
    winter: '屋顶的雪厚得像白蘑菇，红灯笼把雪照成暖橙色',
  },
  shanghai: {
    spring: '江风吹过来带点凉意，对岸的灯一盏接一盏亮了',
    summer: '夏夜阵雨刚停，江面晃着粉紫色的灯影',
    autumn: '梧桐叶落了满街，傍晚江上的晚霞像橘子汽水',
    winter: '江边的风有点冻耳朵，亮灯的塔在夜空里特别清楚',
  },
  suichang: {
    spring: '山谷的晨雾还没散，竹林里全是新笋和泥土味',
    summer: '蓄满雨水的梯田像一块块亮镜子，把天光接住了',
    autumn: '一层层稻田黄透了，山腰小村飘着做长粽的香气',
    winter: '清晨梯田结了一层薄霜，山里安静得只听见竹叶响',
  },
  xianghu: {
    spring: '湖面像没擦干的玻璃，远山淡淡地洇在水里',
    summer: '木栈道边的芦苇绿得发亮，细雨轻轻晃着水波',
    autumn: '芦苇荡全变成金黄色了，夕阳把湖水染得暖融融',
    winter: '起雾的早晨，湖面像没擦干的玻璃',
  },
  beijing: {
    spring: '灰瓦屋檐上掠过鸽哨声，胡同口的槐花刚开',
    summer: '老槐树把青石板遮出大片凉阴，阵雨洗净了红门',
    autumn: '金黄的银杏叶铺在灰瓦上，风里有糖炒栗子香',
    winter: '细雪静静落在青砖灰瓦上，枝头还挂着几个冻红柿',
  },
  xian: {
    spring: '古老的城砖缝里冒出小草，春风顺着城墙跑得很远',
    summer: '太阳落下去以后，青砖还留着白天的余温',
    autumn: '天色刚暗成群青蓝，城墙上的一排红灯笼全亮了',
    winter: '城墙上的红灯笼在冷风细雪里轻轻晃，暖光映着旧砖',
  },
  guilin: {
    spring: '细雨像烟一样拢着青峰，竹筏划开绿绸子似的水',
    summer: '江水清得能数见水底鹅卵石，把脚伸进去凉丝丝的',
    autumn: '秋天的江面平得像块碧玉，一层层山影倒映在水里',
    winter: '薄雾贴着江面慢慢走，远处的青山像淡墨画出来的',
  },
  dali: {
    spring: '苍山腰上系着一条白云带，洱海蓝得晃眼睛',
    summer: '午后的风穿过水边大树，湖面上碎银似地闪着光',
    autumn: '天高得没有一丝杂色，晒在院里的蓝白染布随风鼓起来',
    winter: '冬天的阳光还是暖的，水鸟贴着蓝盈盈的湖面飞',
  },
  chengdu: {
    spring: '竹叶间漏下碎阳光，盖碗茶的盖子轻轻磕出清脆响声',
    summer: '夏雨打在翠竹上沙沙响，竹椅坐上去凉快又踏实',
    autumn: '秋风穿过竹林，铜茶壶嘴冒着一缕白热气',
    winter: '捧着热乎乎的盖碗茶窝在竹椅里，半天都不想起来',
  },
  dunhuang: {
    spring: '风吹过沙脊留下一道道细波纹，沙粒簌簌地轻响',
    summer: '傍晚的沙山还带着日头的暖意，月牙泉绿得像块宝石',
    autumn: '夕阳把连绵的沙丘染成金橙色，风里有远远的驼铃声',
    winter: '清冷的夕光落在金色沙脊上，一弯泉水安安静静映着天',
  },
  harbin: {
    winter: '透亮的冰雕城堡在夜里亮起彩光，呼出的气一下就白了',
  },
  changbaishan: {
    winter: '四周全是厚厚的白雪，温泉池子冒着暖融融的白热气',
  },
  mohe: {
    winter: '冬天的白天好短，刚入夜雪原上就飘起了绿紫色的极光',
  },
  qingdao: {
    summer: '长长的栈桥伸进蓝海里，海风吹过来全是清爽的咸味',
  },
  sailimu: {
    spring: '湖冰刚化开一角，天山雪顶映在宝石蓝的水里，草甸冒出了嫩芽',
    summer: '湖畔开满了金黄的小野花，赛里木湖蓝得像一块透亮的大蓝宝石',
    autumn: '秋风把湖岸草坡吹成浅金色，远处的雪峰在蓝天下格外清晰',
    winter: '整片高山湖安静地结了蓝冰，岸边白雪连着远处的天山雪岭',
  },
  huaniaodao: {
    spring: '海岛的春雾轻轻散开，海角上的黑白老灯塔守着一整片蓝海',
    summer: '白色海边小路旁开满了蓝紫绣球花，傍晚灯塔亮起了暖黄的光',
    autumn: '秋天的海风清清爽爽，站在海角回望，海水蓝得没有一丝杂色',
    winter: '冬日海岛格外安静，海浪拍着礁石，老灯塔的灯光在暮色里很暖',
  },
  otaru: {
    winter: '覆满白雪的运河岸边亮起一排暖黄煤气灯，灯影在静静的水面上晃动',
  },
  jingdezhen: {
    spring: '花窗外落着江南春雨，木架上的青花小碗泛着温润的白瓷光',
    summer: '屋外竹影摇晃，瓷坊里却阴凉安静，刚画好的钴蓝花纹清清爽爽',
    autumn: '秋阳斜斜照进木格窗，一排排素坯和青花瓶安安静静等入窑',
    winter: '外头风冷，古窑瓷坊里暖烘烘的，捧着温热的青花小杯就不想撒手',
  },
  lhasa: {
    spring: '高原的天蓝得像洗过一样，红白相间的宫墙在春阳下格外耀眼',
    summer: '日光城的阳光暖融融的，云朵低得像伸手就能碰到，风却清清爽爽',
    autumn: '金黄的杨树叶映着白墙红檐，远处的雪山在澄澈蓝天下清晰极了',
    winter: '冬日拉萨的太阳晒得身上暖洋洋的，广场上的水池静静映着整座宫殿',
  },
  chongqing: {
    spring: '晚风从嘉陵江面吹过来，层层叠叠的吊脚楼灯火把春夜照得暖哄哄的',
    summer: '江边夜风吹散了热气，吊脚楼金橙色的灯影在水波里一晃一晃',
    autumn: '山城秋夜下过一阵细雨，石阶亮晶晶的，江对岸全是暖融融的万家灯火',
    winter: '江雾轻轻拢着半山腰的暖黄灯火，空气里飘着热腾腾的牛油红汤香气',
  },
  sanya: {
    spring: '弯弯的椰树影落在白沙滩上，浅海像一块透亮的薄荷绿玻璃',
    summer: '晴空下的大海蓝得发亮，白浪花一圈圈漫上细软的沙滩，椰风清爽',
    autumn: '傍晚的椰林吹着软软的海风，天边的晚霞把海湾染成了蜜桃粉橙色',
    winter: '北方在飘雪的时候，这边的阳光还晒得沙滩暖洋洋，海水清澈又温和',
  },
  kyoto: {
    spring: '岚山脚下的桂川水绿盈盈的，渡月桥边飘过几瓣淡粉色的春樱',
    summer: '满山苍翠的枫林与竹影倒映在清溪里，木桥上的风带着山水的凉意',
    autumn: '整座岚山染满了层层叠叠的红枫与金叶，渡月桥横在清亮的秋水之上',
    winter: '薄雪轻轻落在渡月桥的木栏杆上，远山安静得像一幅淡雅的水彩画',
  },
  altay: {
    winter: '粉金色的晨光洒在厚雪木屋顶上，禾木图瓦小村的烟囱升起笔直的暖白炊烟',
  },
  luoyang: {
    spring: '城门下成片的洛阳牡丹开得正好，晚风里都是甜润的花香',
    summer: '夜风拂过应天门高高的飞檐，金灿灿的宫灯把石阶照得透亮',
    autumn: '群青夜色下的朱红城楼格外恢弘，一盏盏牡丹宫灯暖融融地亮着',
    winter: '冬夜清冷，应天门恢弘的暖金灯火却像盛唐的一场暖梦',
  },
  park: {
    spring: '公园小路边的樱花被风吹落了几瓣，湖水绿盈盈的',
    summer: '林荫道里的树影很浓，水边偶尔有蜻蜓点一下水面',
    autumn: '长椅边铺了一地金黄银杏叶，踩上去沙沙响',
    winter: '冬阳晒在安静的长椅上，松树下掉着几颗小松果',
  },
}

// Interactive activities unlocked in the little home once each souvenir has been brought back.
export const SOUVENIR_DO = {
  hangzhou: '泡龙井茶',
  suzhou: '摇丝绸团扇',
  huangshan: '打理迎客松盆景',
  xiamen: '听钢琴音乐盒',
  xuexiang: '点亮雪屋小摆件',
  shanghai: '摇东方明珠水晶球',
  suichang: '尝遂昌长粽',
  xianghu: '尝萧山萝卜干',
  beijing: '看兔儿爷',
  xian: '看小陶马',
  guilin: '摸漓江鹅卵石',
  dali: '看扎染挂布',
  chengdu: '抱熊猫玩偶',
  dunhuang: '摇驼铃',
  harbin: '点亮冰灯城堡',
  changbaishan: '剥长白山温泉蛋',
  mohe: '摇极光水晶球',
  qingdao: '听海螺风铃',
  sailimu: '摸小天鹅木雕',
  huaniaodao: '点亮迷你小灯塔',
  otaru: '看玻璃小企鹅',
  jingdezhen: '用青花杯喝茶',
  lhasa: '摸彩绘小牦牛',
  chongqing: '看迷你小铜锅',
  sanya: '摸椰壳小海豚',
  kyoto: '推红叶不倒翁',
  altay: '摇白桦木小雪橇',
  luoyang: '点亮牡丹小宫灯',
}

const pad2 = (n) => String(n).padStart(2, '0')

export function dateKeyOf(unixSeconds) {
  const d = new Date(unixSeconds * 1000)
  return `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())}`
}

export function fnv1a32(str) {
  let h = 2166136261
  for (let i = 0; i < str.length; i++) {
    h ^= str.charCodeAt(i)
    h = Math.imul(h, 16777619) >>> 0
  }
  return h
}

/** Deterministic all-day home weather seeded by local calendar date (changes only on a new day). */
export function dailyWeatherOf(unixSeconds, seasonOverride = '', weatherOverride = '') {
  const date = dateKeyOf(unixSeconds)
  if (weatherOverride && DAILY_WEATHER_META[weatherOverride]) {
    const meta = DAILY_WEATHER_META[weatherOverride]
    return { date, day: dayText(unixSeconds), kind: weatherOverride, name: meta.name, severe: Boolean(meta.severe), hint: meta.hint }
  }
  const season = seasonOverride || seasonOf(unixSeconds)
  const odds = DAILY_WEATHER_ODDS[season] ?? DAILY_WEATHER_ODDS.autumn
  const roll = fnv1a32(`living-dock-daily-weather-${date}`) % 100
  let acc = 0
  let kind = 'clear'
  for (const [k, w] of odds) {
    acc += w
    if (roll < acc) { kind = k; break }
  }
  const meta = DAILY_WEATHER_META[kind] ?? DAILY_WEATHER_META.clear
  return { date, day: dayText(unixSeconds), kind, name: meta.name, severe: Boolean(meta.severe), hint: meta.hint }
}

/** Returns { name, note } when unixSeconds falls on a festival or configured special day, else null. */
export function specialDayOf(unixSeconds, customDays = {}) {
  const full = dateKeyOf(unixSeconds)
  const mmdd = full.slice(5)
  if (customDays && customDays[full]) return customDays[full]
  if (customDays && customDays[mmdd]) return customDays[mmdd]
  if (LUNAR_SPECIAL_DAYS[full]) return LUNAR_SPECIAL_DAYS[full]
  if (SOLAR_SPECIAL_DAYS[mmdd]) return SOLAR_SPECIAL_DAYS[mmdd]
  return null
}

function partOfDay(unixSeconds) {
  const h = new Date(unixSeconds * 1000).getHours()
  if (h < 6) return '凌晨'
  if (h < 11) return '上午'
  if (h < 14) return '中午'
  if (h < 18) return '下午'
  return '晚上'
}

const WEATHER_WORD = {
  clear: '晴天', cloudy: '阴天', rain: '细雨天', snow: '落雪天',
  storm: '大雨天', blizzard: '风雪天', aurora: '极光雪夜', leaves: '秋风天',
}

function buildAutoRoadNote(placeName, weather, short, special, companion = '', gear = []) {
  const sky = WEATHER_WORD[weather] ?? '好天气'
  const fest = special ? `（恰逢${special.name}）` : ''
  const withWho = companion ? `和${companion}一起` : ''
  const gearHint = Array.isArray(gear) && gear.length
    ? `（行囊带了${gear.map((id) => PACK_ITEMS[id]?.short ?? id).join('、')}）`
    : ''
  if (short) return `${sky}${withWho}出门去${placeName}散步透透气${fest}${gearHint}`
  return `${withWho}出发去${placeName}旅行，那边是${sky}${fest}${gearHint}`
}

function buildAutoBackNote(a, placeName) {
  const tod = partOfDay(a.back || a.left)
  const withWho = a.companion ? `和${a.companion}一起` : ''
  const lanternHint = Array.isArray(a.gear) && a.gear.includes('lantern') ? '，提着暖橙小提灯顺顺利利到家' : ''
  if (a.short_trip) {
    const extraFind = a.bonusFind ? `和${a.bonusFind}` : ''
    return `${tod}${withWho}从${placeName}散步回来了，捡回了${a.find || '小拾物'}${extraFind}${lanternHint}`
  }
  if (a.early) {
    const kept = a.souvenir ? `纪念品「${a.souvenir}」` : '旅行照片'
    return `${tod}${withWho}提前从${placeName}回来了，带回了${kept}${lanternHint}`
  }
  const souvLabel = a.souvenir ? (a.bonusSouvenir ? `两份「${a.souvenir}」` : `「${a.souvenir}」`) : ''
  const brought = souvLabel ? `${souvLabel}和照片` : '旅行照片'
  return `${tod}${withWho}从${placeName}旅行回来了，带回了${brought}${lanternHint}`
}

export function cleanRecipient(raw) {
  const s = String(raw ?? '').trim().replace(/^寄?送?递?留?给[:：\s]*/, '').trim().slice(0, 20)
  return /^(家里|家里的你|小家|自己)$/.test(s) ? '' : s
}

export function cleanCompanion(raw) {
  const s = String(raw ?? '').trim()
    .replace(/^(?:和|跟|陪|约|邀|带着?)[:：\s]*/, '')
    .replace(/(?:一起(?:去|走|同行|出发)?|同行|结伴)$/, '')
    .trim()
    .slice(0, 16)
  return /^(家里|家里的你|小家|自己|一个人|独自)$/.test(s) ? '' : s
}

export function seasonOf(unixSeconds) {
  return SEASONS[new Date(unixSeconds * 1000).getMonth()] ?? 'autumn'
}

export function scenicNote(placeId, season, placeObj = {}, unixSeconds = 0, customDays = {}) {
  const map = placeObj?.notes ?? SCENIC_NOTES[placeId] ?? {}
  const base = map[season] ?? map.winter ?? map.summer ?? Object.values(map)[0] ?? ''
  if (!unixSeconds) return base
  const sp = specialDayOf(unixSeconds, customDays)
  if (!sp) return base
  return base ? `${base}（${sp.name}：${sp.note}）` : `${sp.name}：${sp.note}`
}

export function allowedSeasons(placeId, placeObj = {}) {
  if (Array.isArray(placeObj?.seasons) && placeObj.seasons.length) return placeObj.seasons
  return PLACE_SEASONS[placeId] ?? null
}

export function inSeason(placeId, season, placeObj = {}) {
  const s = allowedSeasons(placeId, placeObj)
  return !s || s.includes(season)
}

export function isShortTrip(placeId, placeObj = {}) {
  return Boolean(placeObj?.short_trip || placeId === 'park')
}

export function tripWeather(placeId, season, rand = 0, homeWeather = '') {
  if (placeId === 'park' && homeWeather && ['clear', 'cloudy', 'rain', 'snow'].includes(homeWeather)) {
    return season === 'autumn' && homeWeather === 'clear' ? 'leaves' : homeWeather
  }
  if (placeId === 'mohe') return 'aurora'
  if (placeId === 'harbin' || placeId === 'changbaishan' || placeId === 'otaru' || placeId === 'altay') return 'snow'
  if (placeId === 'qingdao' || placeId === 'huaniaodao' || placeId === 'lhasa' || placeId === 'sanya') return 'clear'
  if (placeId === 'sailimu') return season === 'winter' ? 'snow' : 'clear'
  if (placeId === 'jingdezhen') return (season === 'spring' || season === 'summer') && rand < 0.65 ? 'rain' : 'clear'
  if (placeId === 'xuexiang') return season === 'winter' ? 'snow' : (season === 'summer' ? 'rain' : (rand < 0.5 ? 'rain' : 'clear'))
  if (season === 'winter') {
    if (['beijing', 'huangshan', 'xian'].includes(placeId)) return 'snow'
    if (['xiamen', 'guilin', 'dali', 'dunhuang', 'chongqing'].includes(placeId)) return 'clear'
    return rand < 0.5 ? 'snow' : 'clear'
  }
  if (season === 'summer') {
    if (['dali', 'dunhuang'].includes(placeId)) return 'clear'
    if (['hangzhou', 'suzhou', 'suichang', 'xianghu', 'guilin', 'chengdu', 'chongqing', 'park'].includes(placeId)) return rand < 0.7 ? 'rain' : 'clear'
    return rand < 0.4 ? 'rain' : 'clear'
  }
  if (season === 'spring') {
    if (['suzhou', 'guilin', 'hangzhou', 'suichang', 'chongqing'].includes(placeId)) return rand < 0.55 ? 'rain' : 'clear'
    return 'clear'
  }
  if (season === 'autumn') {
    if (['beijing', 'suzhou', 'hangzhou', 'shanghai', 'xianghu', 'kyoto', 'luoyang', 'park'].includes(placeId)) return 'leaves'
    return 'clear'
  }
  return 'clear'
}

export class Home {
  constructor({ dataDir, notesDir = '', worldKeepsakesDir = '', places = {}, specialDays = {}, tripMinutes = 0, logger = console, onChange = () => {},
    now = () => Date.now() / 1000, random = Math.random }) {
    this.file = path.join(dataDir, FILE)
    this.places = places
    this.specialDays = specialDays
    this.tripMinutes = tripMinutes
    this.logger = logger
    this.onChange = onChange
    this.now = now
    this.random = random
    this.windowSeason = ''
    this.weatherOverride = ''
    this.lastPinned = null
    this.data = EMPTY()
    try {
      const saved = JSON.parse(fs.readFileSync(this.file, 'utf8'))
      if (saved && typeof saved === 'object') Object.assign(this.data, saved)
    } catch (error) {
      if (error.code !== 'ENOENT') logger.warn?.(`living-dock: home record unreadable (${error.message}), starting empty`)
    }
    if (!Array.isArray(this.data.gifts)) this.data.gifts = []
    if (!Array.isArray(this.data.drawer)) this.data.drawer = []
    if (!Array.isArray(this.data.wishlist)) this.data.wishlist = []
    if (!Array.isArray(this.data.pack)) this.data.pack = []
    this.#normalizeRecords()
    this.notes = new Notes(notesDir, this)
    this.notes.syncReplies()
    this.notesSeen = JSON.stringify(this.notes.state())
    const wkDir = worldKeepsakesDir === false
      ? ''
      : (worldKeepsakesDir || (dataDir ? path.join(dataDir, 'world_keepsakes') : ''))
    this.worldKeepsakes = new WorldKeepsakes(wkDir)
    this.worldKeepsakesSeen = this.worldKeepsakes.fingerprint()
  }

  get fresh() { return !this.data.seeded }

  away() {
    const last = this.data.trips.at(-1)
    return last && !last.home ? last : null
  }

  isInside() { return Boolean(this.data.inside) && !this.away() }

  canGo(place) { return Boolean(this.places[place]?.photos?.length) }

  currentSeason() { return this.windowSeason || seasonOf(this.now()) }

  todayWeatherInfo() {
    const now = this.now()
    const info = dailyWeatherOf(now, this.windowSeason, this.weatherOverride)
    this.data.todayWeather = info.kind
    this.data.todayWeatherDate = info.date
    return info
  }

  rememberFacts(facts = {}) {
    if (facts && typeof facts.season === 'string' && facts.season) this.windowSeason = facts.season
  }

  #normalizeRecords() {
    if (!Array.isArray(this.data.trips)) this.data.trips = []
    if (!Array.isArray(this.data.drawer)) this.data.drawer = []
    if (!Array.isArray(this.data.wishlist)) this.data.wishlist = []
    this.data.pack = parsePackItems(this.data.pack).items
    this.data.wishlist = this.data.wishlist
      .filter((w) => w && typeof w === 'object' && (w.place || w.name))
      .slice(0, MAX_WISHLIST)
      .map((w) => ({
        place: String(w.place || w.name).trim(),
        name: String(w.name || this.places[w.place]?.name || w.place).trim().slice(0, 24),
        reason: String(w.reason ?? '').trim().slice(0, 120),
        addedAt: Number(w.addedAt || 0),
      }))
    const drawerTrips = new Set(this.data.drawer.map((d) => Number(d.tripNo || 0)).filter(Boolean))
    for (let i = 0; i < this.data.trips.length; i++) {
      const t = this.data.trips[i]
      if (!t || typeof t !== 'object') continue
      if (!Number.isInteger(t.tripNo) || t.tripNo <= 0) t.tripNo = i + 1
      const s = t.season || seasonOf(Number(t.left || 0))
      if (!t.season) t.season = s
      if (!t.weather) t.weather = tripWeather(t.place, s)
      if (t.home && t.find && !drawerTrips.has(t.tripNo)) {
        this.data.drawer.push({ name: String(t.find), place: String(t.place || 'park'), at: Number(t.back || t.left || 0), tripNo: t.tripNo })
        drawerTrips.add(t.tripNo)
      }
    }
  }

  changed() {
    this.todayWeatherInfo()
    try {
      fs.mkdirSync(path.dirname(this.file), { recursive: true })
      fs.writeFileSync(this.file + '.tmp', JSON.stringify(this.data, null, 1))
      fs.renameSync(this.file + '.tmp', this.file)
    } catch (error) {
      this.logger.warn?.(`living-dock: could not save the home record: ${error.message}`)
    }
    const view = this.view()
    this.notesSeen = JSON.stringify(view.notes)
    this.worldKeepsakesSeen = this.worldKeepsakes.fingerprint()
    this.onChange(view)
  }

  view() {
    this.todayWeatherInfo()
    const { notes_read, activities, wall_slots, ...rest } = this.data
    return {
      ...rest,
      notes: this.notes.state(),
      world_keepsakes: this.worldKeepsakes.list(60),
      world_keepsakes_count: this.worldKeepsakes.count(),
    }
  }

  tick() {
    let changed = false
    const now = this.now()
    if (this.#syncDailyState(now, this.currentSeason()).rolledDay) changed = true

    const a = this.away()
    if (a && !a.short_trip && !a.postcard && now >= a.postcard_at) {
      a.postcard = true
      this.data.unseen += 1
      this.logger.info?.(`living-dock: postcard from ${a.place}`)
      changed = true
    }
    if (a && now >= a.back) {
      this.#comeHome(a)
      this.logger.info?.(`living-dock: back from ${a.place}`)
      changed = true
    }
    if (this.data.chosen && now >= this.data.chosen.until) {
      this.data.chosen = null
      changed = true
    }
    if (this.data.table_gift && now >= this.data.table_gift.until) {
      this.data.table_gift = null
      changed = true
    }
    if (this.data.stoveWarm && now >= this.data.stoveWarm.until) {
      this.data.stoveWarm = null
      changed = true
    }
    this.ticks = (this.ticks ?? 0) + 1
    if (this.ticks % 5 === 0 && this.notes.syncReplies()) changed = true
    const notes = this.ticks % 5 === 0 ? JSON.stringify(this.notes.state()) : this.notesSeen
    const wkFp = this.ticks % 5 === 0 ? this.worldKeepsakes.fingerprint() : this.worldKeepsakesSeen
    if (notes !== this.notesSeen || wkFp !== this.worldKeepsakesSeen) {
      this.notesSeen = notes
      this.worldKeepsakesSeen = wkFp
      if (!changed) this.onChange(this.view())
    }
    if (changed) this.changed()
  }

  handle(msg) {
    const busy = this.away() ? 'away' : ''
    const d = this.data
    switch (msg.op) {
      case 'look':
        return ''
      case 'do': {
        if (busy) return busy
        if (!this.isInside()) return 'outside'
        const name = this.#activity(String(msg.activity ?? ''))
        if (!name) return 'unknown_activity'
        const minutes = Math.min(Math.max(Number(msg.minutes) || 20, 1), 240)
        const now = this.now()
        d.chosen = { name, until: now + minutes * 60, reason: String(msg.reason ?? '').slice(0, 100) }
        if (/做饭|汤圆|饺子/.test(name)) {
          const dish = name.includes('汤圆') ? '桂花甜汤圆' : (name.includes('饺子') ? '热腾腾水饺' : '家常热菜')
          d.stoveWarm = { dish, at: now, until: now + Math.max(minutes * 60, 2 * 3600) }
        }
        break
      }
      case 'enter':
        if (busy) return busy
        if (this.isInside()) return 'already_inside'
        d.inside = true
        break
      case 'leave':
        if (busy) return busy
        if (!this.isInside()) return 'not_inside'
        d.inside = false
        d.chosen = null
        break
      case 'pack': {
        if (busy) return busy
        const action = String(msg.action || 'pack').toLowerCase()
        if (action === 'clear') {
          d.pack = []
          break
        }
        const parsed = parsePackItems(msg.items)
        if (!parsed.items.length) return 'unknown_pack_item'
        d.pack = parsed.items
        break
      }
      case 'stroll':
      case 'travel': {
        if (busy) return busy
        const now = this.now()
        // #3 回家后的那半天（余韵冷却）：刚回家先歇脚整理照片与行李，不立刻连轴转出门
        if (Number(d.afterglowUntil || 0) > now) return 'resting_after_trip'
        const place = msg.op === 'stroll' ? String(msg.place || 'park') : String(msg.place ?? '')
        if (!this.canGo(place)) return 'unknown_place'
        const season = msg.season || this.currentSeason()
        const pObj = this.places[place] ?? {}
        if (!inSeason(place, season, pObj)) return 'wrong_season'
        const short = msg.op === 'stroll' || isShortTrip(place, pObj)
        const inlinePack = msg.pack !== undefined ? parsePackItems(msg.pack).items : null
        const gear = inlinePack && inlinePack.length ? inlinePack : (Array.isArray(d.pack) ? [...d.pack] : [])
        const hasUmbrella = gear.includes('umbrella')
        const tw = this.todayWeatherInfo()
        // #6 天气影响行程 + 晴雨小折伞联动：大雪不出门；大雨时除非带了伞去室内目的地，否则不出门；小雨散步带伞可成行，没带伞改窗边看雨
        if (tw.severe && !(tw.kind === 'storm' && !short && hasUmbrella && isIndoorPlace(place, pObj))) {
          d.weatherNote = { date: tw.date, kind: tw.kind, name: tw.name, text: `今天外面${tw.name}，不适合出门，留在小家里听雨看雪` }
          this.changed()
          return 'bad_weather'
        }
        if (short && tw.kind === 'rain' && !hasUmbrella) {
          d.inside = true
          d.chosen = { name: '在窗边看雨', until: now + 45 * 60, reason: '外面下着小雨，没带伞不去公园了，在家听雨' }
          d.rainyStrollAt = now
          d.weatherNote = { date: tw.date, kind: tw.kind, name: tw.name, text: '外面下着小雨，短途散步改成了在家窗边看雨' }
          break
        }
        const hrs = pObj.hours ?? PLACE_HOURS[place] ?? (short ? SHORT_HOURS : HOURS)
        let length = this.tripMinutes > 0 ? this.tripMinutes * 60
          : (hrs[0] + this.random() * (hrs[1] - hrs[0])) * 3600
        if (this.tripMinutes <= 0 && gear.includes('lantern')) {
          length = Math.round(length * 0.85)
        }
        const to = short ? '' : cleanRecipient(msg.to)
        const companion = cleanCompanion(msg.companion)
        const weather = tripWeather(place, season, this.random(), tw.kind)
        // 应季与看天自动穿衣：去雪地/严冬自动换冬装、雨天自动换小黄雨衣、炎夏晴天自动换夏装
        let autoDressed = ''
        if (!msg.keep_outfit) {
          const fit = recommendedOutfitFor({ place, weather, season, homeWeather: tw.kind })
          if (fit && OUTFITS[fit] && fit !== (d.outfit || 'maid')) {
            d.outfit = fit
            autoDressed = OUTFITS[fit]
          }
        }
        const special = specialDayOf(now, this.specialDays)
        const customRoad = String(msg.road_note ?? '').trim().slice(0, 160)
        const roadNote = customRoad || buildAutoRoadNote(pObj.name ?? place, weather, short, special, companion, gear)
        const tripNo = (d.trips.reduce((m, x, idx) => Math.max(m, Number(x.tripNo || idx + 1)), 0)) + 1
        d.trips.push({
          tripNo, place, left: now, back: now + length, postcard_at: short ? now + length : now + length * 0.5,
          ...(short ? { short_trip: true } : {}),
          ...(companion ? { companion } : {}),
          ...(gear.length ? { gear } : {}),
          outfit: d.outfit || 'maid',
          ...(autoDressed ? { autoDressed } : {}),
          message: String(msg.message ?? ''), ...(to ? { to } : {}), season, weather, roadNote, backNote: '',
          postcard: false, home: false, photo: '', souvenir: '',
        })
        d.pack = []
        if (d.magazine === place) d.magazine = ''
        d.inside = false
        d.chosen = null
        break
      }
      case 'come_back': {
        const a = this.away()
        if (!a) return 'not_away'
        if (!a.short_trip) a.early = msg.keep === 'souvenir' ? 'souvenir' : 'photo'
        const customBack = String(msg.back_note ?? '').trim().slice(0, 160)
        if (customBack) a.backNote = customBack
        a.back = Math.min(a.back, this.now())
        a.postcard_at = Math.min(a.postcard_at, a.back)
        break
      }
      case 'postcard': {
        const a = this.away()
        if (!a) return 'not_away'
        if (a.short_trip) return 'short_trip_no_postcard'
        if (a.postcard) return 'postcard_sent'
        if (msg.text !== undefined) a.message = String(msg.text ?? '')
        if (msg.road_note !== undefined) {
          const rn = String(msg.road_note ?? '').trim().slice(0, 160)
          if (rn) a.roadNote = rn
        }
        if (msg.to !== undefined) {
          const to = cleanRecipient(msg.to)
          if (to) a.to = to; else delete a.to
        }
        break
      }
      case 'gift': {
        if (busy) return busy
        if (!this.isInside()) return 'outside'
        const to = cleanRecipient(msg.to)
        if (!to) return 'missing_recipient'
        const pid = this.#findOwnedSouvenir(String(msg.item ?? ''))
        if (!pid) return 'no_souvenir'
        const now = this.now()
        const note = String(msg.message ?? '').trim().slice(0, 120)
        d.gifts = Array.isArray(d.gifts) ? d.gifts : []
        const share = SHARE_ITEMS[pid]
        if (share) {
          d.table_gift = { place: pid, item: share.item, to, message: note, at: now, until: now + 6 * 3600 }
          d.gifts.push({ place: pid, item: share.item, to, message: note, at: now, kind: 'share' })
          const act = this.#activity(share.doName)
          if (act) d.chosen = { name: act, until: now + 300, reason: `给${to}准备` }
        } else {
          // 重复纪念品规则（含小挎包额外多装回的那件）：每次只送出其中 1 件，送完后柜格保留已送出记录
          const primaryTarget = d.trips.find((t) => t.home && t.place === pid && t.souvenir && !t.gifted)
          const bonusTarget = primaryTarget ? null : d.trips.find((t) => t.home && t.place === pid && t.souvenir && t.bonusSouvenir && !t.bonusGiftedTo)
          const target = primaryTarget || bonusTarget
          if (primaryTarget) primaryTarget.gifted = to
          else if (bonusTarget) bonusTarget.bonusGiftedTo = to
          const remaining = d.trips.reduce((sum, t) => {
            if (!t.home || t.place !== pid || !t.souvenir) return sum
            return sum + (t.gifted ? 0 : 1) + (t.bonusSouvenir && !t.bonusGiftedTo ? 1 : 0)
          }, 0)
          const itemName = this.places[pid]?.souvenir ?? pid
          d.gifts.push({
            place: pid, item: itemName, to, message: note, at: now, kind: 'keepsake',
            tripNo: target?.tripNo ?? 0, remaining,
          })
          if (remaining === 0 && d.table_gift?.place === pid) d.table_gift = null
        }
        break
      }
      case 'wishlist': {
        const action = String(msg.action || 'add').toLowerCase()
        if (!Array.isArray(d.wishlist)) d.wishlist = []
        if (action === 'clear') {
          d.wishlist = []
          break
        }
        const rawPlace = String(msg.place ?? '').trim()
        const rawName = String(msg.name ?? rawPlace).trim().slice(0, 24)
        if (action === 'remove') {
          if (!rawPlace && !rawName) return 'empty_wish'
          const beforeLen = d.wishlist.length
          d.wishlist = d.wishlist.filter((w) =>
            w.place !== rawPlace && w.name !== rawName && !w.name.includes(rawName) && !rawName.includes(w.name))
          if (d.wishlist.length === beforeLen) return 'not_in_wishlist'
          break
        }
        if (!rawPlace && !rawName) return 'empty_wish'
        const pObj = this.places[rawPlace]
        if (pObj && isShortTrip(rawPlace, pObj)) return 'short_trip_not_wish'
        const key = pObj ? rawPlace : rawName
        const displayName = pObj?.name ?? rawName
        const reason = String(msg.reason ?? '').trim().slice(0, 120)
        const existing = d.wishlist.find((w) => w.place === key || w.name === displayName)
        if (existing) {
          if (reason) existing.reason = reason
          existing.addedAt = this.now()
          break
        }
        if (d.wishlist.length >= MAX_WISHLIST) return 'wishlist_full'
        d.wishlist.push({ place: key, name: displayName, reason, addedAt: this.now() })
        break
      }
      case 'pin_photo': {
        if (busy) return busy
        if (!this.isInside()) return 'outside'
        const target = this.#findTripPhoto(msg.trip_no, msg.place)
        if (!target) return 'no_trip_photo'
        const unpin = Boolean(msg.unpin)
        if (unpin) {
          delete target.photoPinned
          this.lastPinned = { tripNo: target.tripNo, place: target.place, name: this.places[target.place]?.name ?? target.place, unpinned: true }
        } else {
          if (!target.photoPinned) {
            const curPinned = d.trips.filter((t) => t.home && t.photo && t.photoPinned).length
            if (curPinned >= MAX_PINNED_PHOTOS) return 'pin_wall_full'
            target.photoPinned = true
          }
          this.lastPinned = { tripNo: target.tripNo, place: target.place, name: this.places[target.place]?.name ?? target.place, unpinned: false }
        }
        break
      }
      case 'note': {
        if (busy) return busy
        if (!this.isInside()) return 'outside'
        const text = String(msg.text ?? '').trim().slice(0, 300)
        if (!text) return 'empty_note'
        const to = cleanRecipient(msg.to)
        if (!this.notes.write(text, to)) return 'note_failed'
        this.lastNoteTo = to
        break
      }
      case 'dress': {
        if (busy) return busy
        if (!this.isInside()) return 'outside'
        const outfit = String(msg.outfit ?? '')
        if (!OUTFITS[outfit]) return 'unknown_outfit'
        if (outfit === (d.outfit || 'maid')) return 'already_wearing'
        d.outfit = outfit
        d.outfitManualDate = this.todayWeatherInfo().date
        d.chosen = d.activities?.includes(DRESS) ? { name: DRESS, until: this.now() + 120, reason: '' } : null
        break
      }
      default:
        return 'unknown_op'
    }
    this.logger.info?.(`living-dock: she chose ${msg.op}`)
    d.started = true
    this.changed()
    if (msg.op === 'come_back') this.tick()
    return ''
  }

  report(facts = {}) {
    this.rememberFacts(facts)
    const d = this.data
    const a = this.away()
    const now = this.now()
    const date = new Date(now * 1000)
    const inside = this.isInside()
    const season = (facts.season ?? this.windowSeason) || SEASONS[date.getMonth()]
    const { tw, rolledDay } = this.#syncDailyState(now, season)
    const special = specialDayOf(now, this.specialDays)

    const cards = this.#withPostcards()
    const wallCards = cards.filter((t) => !t.to)
    const longEntries = Object.entries(this.places).filter(([id, p]) => !isShortTrip(id, p) && this.canGo(id))
    const openPlaces = longEntries.filter(([id, p]) => inSeason(id, season, p)).map(([id, p]) => ({
      id, name: p.name ?? id, indoor: isIndoorPlace(id, p),
    }))
    const indoorPlaces = openPlaces.filter((p) => p.indoor)
    const closedPlaces = longEntries.filter(([id, p]) => !inSeason(id, season, p))
      .map(([id, p]) => ({ id, name: p.name ?? id, seasons: allowedSeasons(id, p) ?? [] }))
    const completedLongTrips = d.trips.filter((t) => t.home && !t.short_trip)
    const completedCount = completedLongTrips.length
    const visitedIds = [...new Set(completedLongTrips.map((t) => t.place))]
    const strolls = d.trips.filter((t) => t.short_trip && t.home)
    const souvGroups = this.#souvenirGroups()
    const recentReturn = !a && d.last_return && (now - Number(d.last_return.at || 0) < 86400) ? d.last_return : null
    const afterglowActive = !a && Number(d.afterglowUntil || 0) > now
    const wishlistView = (d.wishlist ?? []).map((w) => {
      const pObj = this.places[w.place]
      const known = Boolean(pObj && this.canGo(w.place))
      const sReady = known ? inSeason(w.place, season, pObj) : false
      const wReady = sReady && !tw.severe
      return {
        place: w.place,
        name: pObj?.name ?? w.name,
        reason: w.reason || '',
        addedAt: w.addedAt || 0,
        known,
        seasonReady: sReady,
        ready: wReady,
        seasons: known ? (allowedSeasons(w.place, pObj) ?? []) : [],
      }
    })
    const pinnedPhotos = d.trips
      .filter((t) => t.home && t.photo && t.photoPinned)
      .map((t) => ({
        tripNo: t.tripNo,
        place: t.place,
        name: this.places[t.place]?.name ?? t.place,
        short: this.places[t.place]?.short ?? t.place,
        photo: t.photo,
        at: t.back || t.left,
        companion: t.companion || '',
      }))

    const r = {
      inside, leaving: false,
      hour: facts.hour ?? Math.round((date.getHours() + date.getMinutes() / 60) * 100) / 100,
      season,
      weather: facts.weather ?? null,
      todayWeather: tw.kind,
      today_weather: tw,
      weather_note: d.weatherNote?.date === tw.date ? d.weatherNote : null,
      special_day: special,
      at: inside ? String(facts.at ?? '') : '',
      places: openPlaces,
      indoor_places: indoorPlaces,
      seasonal_places: closedPlaces,
      can_stroll: this.canGo('park') && !tw.severe,
      trips: completedCount,
      milestones: {
        completed_trips: completedCount,
        wide_wall: completedCount >= 10,
        extra_shelf: completedCount >= 10,
        footprint_map: completedCount >= 20,
        visited_places: visitedIds.map((id) => ({ id, name: this.places[id]?.short ?? id })),
        total_places: longEntries.length,
      },
      strolls: strolls.length,
      last_stroll: strolls.length ? `${dayText(strolls.at(-1).back)}去${this.places[strolls.at(-1).place]?.name ?? '附近公园'}捡回了${strolls.at(-1).find || '小拾物'}` : '',
      drawer: this.#drawerView(),
      last_return: recentReturn,
      afterglow: afterglowActive ? {
        until: Number(d.afterglowUntil),
        minutes_left: Math.max(1, Math.ceil((Number(d.afterglowUntil) - now) / 60)),
        name: d.last_return?.name || '外面',
        tripNo: d.last_return?.tripNo || 0,
      } : null,
      wishlist: wishlistView,
      last_wish_fulfilled: d.last_wish_fulfilled && (now - Number(d.last_wish_fulfilled.at || 0) < 86400) ? d.last_wish_fulfilled : null,
      pinned_photos: pinnedPhotos,
      last_pinned: this.lastPinned,
      postcards: cards.length,
      wall_postcards: wallCards.length,
      postcards_by_place: this.#postcardsByPlace(cards),
      souvenirs: souvGroups.filter((g) => g.count > 0).map((g) => g.name),
      souvenir_items: souvGroups,
      wall: this.#wall(completedCount), sent_to: this.#sentTo(), shelf: this.#shelf(souvGroups),
      gifts: this.#giftLabels(),
      last_gift: Array.isArray(d.gifts) && d.gifts.length ? d.gifts.at(-1) : null,
      table_gift: d.table_gift && now < d.table_gift.until ? d.table_gift : null,
      stove_warm: d.stoveWarm && now < d.stoveWarm.until ? {
        dish: d.stoveWarm.dish,
        until: d.stoveWarm.until,
        minutes_left: Math.max(1, Math.ceil((d.stoveWarm.until - now) / 60)),
      } : null,
      world_keepsakes: this.worldKeepsakes.list(60),
      world_keepsakes_count: this.worldKeepsakes.count(),
      away: null, magazine: null, doing: null, activities: this.#allActivities(),
      outfit: OUTFITS[d.outfit] ?? OUTFITS.maid, outfits: Object.values(OUTFITS),
      pack: (d.pack ?? []).map((id) => PACK_ITEMS[id]).filter(Boolean).map((it) => ({
        id: it.id, name: it.name, short: it.short, effect: it.effect,
      })),
      pack_catalog: Object.values(PACK_ITEMS).map((it) => ({
        id: it.id, name: it.name, short: it.short, effect: it.effect,
      })),
      wardrobe_unlocks: this.#wardrobeUnlocks(),
      journal_count: d.trips.length,
      last_note_to: this.lastNoteTo || '',
    }
    if (inside && d.chosen && now < d.chosen.until) {
      r.doing = { name: d.chosen.name, reason: d.chosen.reason, minutes_left: Math.ceil((d.chosen.until - now) / 60) }
      if (typeof facts.arrived === 'boolean') r.doing.arrived = facts.arrived
    }
    if (a) {
      const tripSeason = a.season || seasonOf(a.left)
      r.away = {
        tripNo: a.tripNo,
        place: a.place, name: this.places[a.place]?.name ?? a.place, left: a.left, back: a.back,
        short_trip: Boolean(a.short_trip),
        companion: a.companion || '',
        gear: (a.gear ?? []).map((id) => PACK_ITEMS[id]?.name ?? id),
        outfit: OUTFITS[a.outfit] ?? '',
        auto_dressed: a.autoDressed || '',
        weather: a.weather || tripWeather(a.place, tripSeason),
        roadNote: a.roadNote || '',
        postcard: a.postcard, wrote: Boolean(a.message), to: a.to || '',
        scenic: scenicNote(a.place, tripSeason, this.places[a.place], a.left, this.specialDays),
      }
    }
    let changed = false
    if (d.magazine) {
      r.magazine = { id: d.magazine, name: this.places[d.magazine]?.short ?? d.magazine, new: Boolean(d.magazine_new) }
      changed = Boolean(d.magazine_new)
      d.magazine_new = false
    }
    r.notes = inside ? this.notes.take() : []
    r.notes_waiting = this.notes.unread().length
    if (changed || rolledDay || r.notes.length) this.changed()
    return r
  }

  #syncDailyState(now, season) {
    const prevDate = this.data.todayWeatherDate
    const tw = dailyWeatherOf(now, season, this.weatherOverride)
    this.data.todayWeather = tw.kind
    this.data.todayWeatherDate = tw.date
    let rolledDay = false
    if (prevDate && prevDate !== tw.date) {
      rolledDay = true
      if (!this.away() && this.data.outfitManualDate !== tw.date) {
        const dailyFit = recommendedOutfitFor({ weather: tw.kind, season, homeWeather: tw.kind }) || 'maid'
        if (OUTFITS[dailyFit] && this.data.outfit !== dailyFit) this.data.outfit = dailyFit
      }
    }
    return { tw, rolledDay }
  }

  world(msg) {
    if (Array.isArray(msg.activities)) this.data.activities = msg.activities.map(String).slice(0, 80)
    if (Number.isInteger(msg.wall_slots)) this.data.wall_slots = msg.wall_slots
    this.changed()
  }

  user(msg) {
    if (msg.op === 'magazine' && (this.places[msg.place] && !isShortTrip(msg.place, this.places[msg.place]) || msg.place === '')) {
      this.data.magazine = msg.place
      this.data.magazine_new = msg.place !== ''
    } else if (msg.op === 'pack' && !this.away()) {
      this.data.pack = parsePackItems(msg.items).items
    } else if (msg.op === 'seen') {
      if (!this.data.unseen) return
      this.data.unseen = 0
    } else {
      return
    }
    this.data.started = true
    this.changed()
  }

  seed(data) {
    if (!this.fresh || !data || typeof data !== 'object' || !Array.isArray(data.trips) || !data.trips.length) return false
    const num = (v) => (Number.isFinite(Number(v)) ? Number(v) : 0)
    const have = new Set(this.data.trips.map((t) => `${t.place}@${t.left}`))
    const old = data.trips.filter((t) => t && typeof t.place === 'string' && t.home).map((t) => {
      const to = cleanRecipient(t.to)
      const companion = cleanCompanion(t.companion)
      const s = typeof t.season === 'string' && t.season ? t.season : seasonOf(num(t.left))
      const short = Boolean(t.short_trip || isShortTrip(t.place, this.places[t.place]))
      return {
        place: t.place, left: num(t.left), back: num(t.back), postcard_at: num(t.postcard_at),
        ...(short ? { short_trip: true } : {}),
        ...(companion ? { companion } : {}),
        message: String(t.message ?? ''), ...(to ? { to } : {}),
        season: s,
        weather: typeof t.weather === 'string' && t.weather ? t.weather : tripWeather(t.place, s),
        roadNote: String(t.roadNote ?? ''),
        backNote: String(t.backNote ?? ''),
        ...(t.reply && typeof t.reply === 'object' ? { reply: t.reply } : {}),
        postcard: short ? false : true, home: true, photo: String(t.photo ?? ''), souvenir: String(t.souvenir ?? ''),
        ...(t.photoPinned ? { photoPinned: true } : {}),
        ...(t.find ? { find: String(t.find) } : {}),
        ...(t.gifted ? { gifted: String(t.gifted) } : {}),
        ...(t.early ? { early: t.early === 'souvenir' ? 'souvenir' : 'photo' } : {}),
      }
    }).filter((t) => !have.has(`${t.place}@${t.left}`))
    const away = this.away()
    const done = this.data.trips.filter((t) => t !== away).concat(old).sort((a, b) => a.left - b.left)
    this.data.trips = away ? [...done, away] : done
    this.data.trips.forEach((t, idx) => { t.tripNo = idx + 1 })
    this.#normalizeRecords()
    this.data.seeded = true
    if (!this.data.started) {
      this.data.magazine = String(data.magazine ?? '')
      for (const key of ['magazine_new', 'inside']) this.data[key] = Boolean(data[key])
      this.data.note_left = num(data.note_left)
    }
    this.data.unseen = num(this.data.unseen) + num(data.unseen)
    if (data.notes_read && typeof data.notes_read === 'object') {
      this.data.notes_read = { ...Object.fromEntries(Object.entries(data.notes_read).map(([k, v]) => [String(k), num(v)])),
        ...this.data.notes_read }
    }
    this.logger.info?.(`living-dock: took over the window's record (${old.length} old trips)`)
    this.data.started = true
    this.changed()
    this.tick()
    return true
  }

  #comeHome(a) {
    a.home = true
    this.data.inside = true
    const gear = Array.isArray(a.gear) ? a.gear : []
    const place = this.places[a.place] ?? {}
    const placeName = place.name ?? a.place
    const had = this.data.trips.filter((t) => t !== a && t.place === a.place).map((t) => t.photo)
    const photos = place.photos ?? []
    const fresh = photos.filter((p) => !had.includes(p))
    const pool = fresh.length ? fresh : photos
    a.photo = pool.length ? pool[Math.floor(this.random() * pool.length)] : ''
    if (a.short_trip) {
      a.postcard = false
      a.souvenir = ''
      const s = a.season || seasonOf(a.left)
      a.find = PARK_FINDS[s] ?? '一片落叶'
      if (!Array.isArray(this.data.drawer)) this.data.drawer = []
      if (!this.data.drawer.some((d) => d.tripNo === a.tripNo && d.name === a.find)) {
        this.data.drawer.push({ name: a.find, place: a.place, at: a.back, tripNo: a.tripNo })
      }
      if (gear.includes('satchel')) {
        a.bonusFind = PARK_BONUS_FINDS[s] ?? '圆润小石子'
        if (!this.data.drawer.some((d) => d.tripNo === a.tripNo && d.name === a.bonusFind)) {
          this.data.drawer.push({ name: a.bonusFind, place: a.place, at: a.back, tripNo: a.tripNo })
        }
      }
    } else {
      a.postcard = true
      a.souvenir = place.souvenir ?? ''
      if (a.early === 'photo') a.souvenir = ''
      if (a.early === 'souvenir') a.photo = ''
      if (a.souvenir && !a.early && gear.includes('satchel')) {
        a.bonusSouvenir = true
      }
      // #2 心愿单达成：去过自己心愿单里的地方后自动划掉并记下圆梦余韵
      if (Array.isArray(this.data.wishlist) && this.data.wishlist.length) {
        const shortName = place.short ?? ''
        const hitIdx = this.data.wishlist.findIndex((w) =>
          w.place === a.place || w.name === placeName || (shortName && w.name.includes(shortName)))
        if (hitIdx >= 0) {
          this.data.wishlist.splice(hitIdx, 1)
          a.wishFulfilled = true
          this.data.last_wish_fulfilled = { place: a.place, name: placeName, tripNo: a.tripNo, at: a.back }
        }
      }
    }
    if (!a.backNote) a.backNote = buildAutoBackNote(a, placeName)
    this.data.last_return = {
      tripNo: a.tripNo, place: a.place, name: placeName, at: a.back, text: a.backNote,
      companion: a.companion || '',
    }
    // #3 回家后的那半天（歇脚冷却）：长途回家歇 2 小时，短途散步回家歇 30 分钟；带了保温壶则减半
    let restSec = this.tripMinutes > 0
      ? Math.max(60, Math.round(this.tripMinutes * 15))
      : (a.short_trip ? 1800 : 7200)
    if (gear.includes('flask')) {
      restSec = Math.max(30, Math.round(restSec * 0.5))
    }
    this.data.afterglowUntil = Number(a.back || this.now()) + restSec
    this.data.unseen += 1
  }

  #wardrobeUnlocks() {
    const done = this.data.trips.filter((t) => t.home && !t.short_trip)
    return WARDROBE_UNLOCKS.map((u) => {
      const hit = done.find((t) =>
        u.places.includes(t.place) ||
        (u.winterPlaces.includes(t.place) && (t.season === 'winter' || t.weather === 'snow')))
      return {
        id: u.id,
        name: u.name,
        short: u.short,
        hint: u.hint,
        unlocked: Boolean(hit),
        tripNo: hit?.tripNo ?? 0,
        placeName: hit ? (this.places[hit.place]?.short ?? this.places[hit.place]?.name ?? hit.place) : '',
      }
    })
  }

  #findTripPhoto(tripNoRaw, placeRaw) {
    const tno = Number(tripNoRaw || 0)
    const completedWithPhoto = this.data.trips.filter((t) => t.home && t.photo)
    if (Number.isInteger(tno) && tno > 0) {
      return completedWithPhoto.find((t) => t.tripNo === tno) ?? null
    }
    const q = String(placeRaw ?? '').trim()
    if (q) {
      for (let i = completedWithPhoto.length - 1; i >= 0; i--) {
        const t = completedWithPhoto[i]
        const p = this.places[t.place] ?? {}
        const names = [t.place, p.name, p.short].filter(Boolean)
        if (names.some((n) => n === q || n.includes(q) || q.includes(n))) return t
      }
      return null
    }
    return completedWithPhoto.at(-1) ?? null
  }

  #drawerView() {
    return (this.data.drawer ?? []).map((item) => ({
      name: item.name,
      place: item.place,
      placeName: this.places[item.place]?.name ?? '附近公园',
      at: item.at,
      day: dayText(item.at),
      tripNo: item.tripNo,
    }))
  }

  #allActivities() {
    const out = [...(this.data.activities ?? [])]
    const add = (name) => { if (name && !out.includes(name)) out.push(name) }
    const now = this.now()
    const season = this.currentSeason()
    const tw = this.todayWeatherInfo()
    const sp = specialDayOf(now, this.specialDays)
    const kind = sp?.kind || ''
    if (tw.kind === 'rain' || tw.kind === 'storm' || this.data.chosen?.name === '在窗边看雨') {
      add('在窗边看雨')
    }
    if (season === 'winter' || ['dongzhi', 'yuanxiao', 'newyear', 'spring_festival', 'winter_warm', 'laba'].includes(kind)) {
      add('煮甜汤圆')
    }
    if (season === 'winter' || ['dongzhi', 'xiaonian', 'chuxi', 'spring_festival'].includes(kind)) {
      add('包热饺子')
    }
    if (season === 'winter' && (['snow', 'blizzard'].includes(tw.kind) || ['dongzhi', 'newyear', 'chuxi', 'spring_festival', 'yuanxiao', 'winter_warm'].includes(kind))) {
      add('堆小雪人')
    }
    if (['dongzhi', 'newyear', 'xiaonian', 'chuxi', 'spring_festival', 'yuanxiao', 'zhongqiu', 'anniversary', 'winter_warm'].includes(kind)) {
      add('点亮门廊红灯笼')
    }
    if (kind === 'zhongqiu') {
      add('赏月吃月饼')
    }
    for (const p of this.#souvenirs()) {
      const act = this.places[p]?.souvenir_do ?? SOUVENIR_DO[p]
      add(act)
    }
    return out
  }

  #activity(text) {
    text = text.trim()
    if (!text) return ''
    const list = this.#allActivities()
    return list.find((n) => n === text) ?? list.find((n) => n.includes(text) || text.includes(n)) ?? ''
  }

  #findOwnedSouvenir(raw) {
    const q = raw.trim()
    if (!q) return ''
    const owned = this.#souvenirs()
    if (SOUVENIR_ALIASES[q] && owned.includes(SOUVENIR_ALIASES[q])) return SOUVENIR_ALIASES[q]
    for (const [alias, pid] of Object.entries(SOUVENIR_ALIASES)) {
      if ((q.includes(alias) || alias.includes(q)) && owned.includes(pid)) return pid
    }
    for (const pid of owned) {
      const p = this.places[pid] ?? {}
      const names = [pid, p.souvenir, p.short, p.name, ...(SHARE_ITEMS[pid]?.keys ?? [])].filter(Boolean)
      if (names.some((n) => n === q || n.includes(q) || q.includes(n))) return pid
    }
    return ''
  }

  #withPostcards() { return this.data.trips.filter((t) => t.postcard) }

  #postcardsByPlace(cards) {
    const counts = new Map()
    for (const t of cards) counts.set(t.place, (counts.get(t.place) ?? 0) + 1)
    return [...counts.entries()].map(([id, count]) => `${this.places[id]?.short ?? id} ${count} 张`)
  }

  #souvenirs() {
    const out = []
    for (const t of this.data.trips) {
      const hasMain = t.home && t.souvenir && !t.gifted
      const hasBonus = t.home && t.souvenir && t.bonusSouvenir && !t.bonusGiftedTo
      if ((hasMain || hasBonus) && !out.includes(t.place)) out.push(t.place)
    }
    return out
  }

  #souvenirGroups() {
    const map = new Map()
    for (const t of this.data.trips) {
      if (!t.home || !t.souvenir) continue
      let g = map.get(t.place)
      if (!g) {
        g = {
          place: t.place,
          name: this.places[t.place]?.souvenir ?? t.souvenir,
          count: 0,
          totalBrought: 0,
          giftedCount: 0,
          giftedTo: [],
          tripNos: [],
          latestTrip: t,
        }
        map.set(t.place, g)
      }
      const copies = 1 + (t.bonusSouvenir ? 1 : 0)
      g.totalBrought += copies
      g.latestTrip = t
      let activeCopies = 0
      if (t.gifted) {
        g.giftedCount += 1
        const who = String(t.gifted)
        if (who && !g.giftedTo.includes(who)) g.giftedTo.push(who)
      } else {
        activeCopies += 1
      }
      if (t.bonusSouvenir) {
        if (t.bonusGiftedTo) {
          g.giftedCount += 1
          const bwho = String(t.bonusGiftedTo)
          if (bwho && !g.giftedTo.includes(bwho)) g.giftedTo.push(bwho)
        } else {
          activeCopies += 1
        }
      }
      if (activeCopies > 0) {
        g.count += activeCopies
        g.tripNos.push(t.tripNo)
      }
    }
    return [...map.values()]
  }

  #label(t, when) { return `${dayText(t[when])}·${this.places[t.place]?.short ?? t.place}` }

  #wall(completedCount = 0) {
    const cards = this.#withPostcards().filter((t) => !t.to).reverse()
    let slots = Number.isInteger(this.data.wall_slots) ? this.data.wall_slots : cards.length
    if (completedCount >= 10 && Number.isInteger(this.data.wall_slots)) {
      slots = Math.max(slots, 12)
    }
    return cards.slice(0, slots).map((t) => this.#label(t, 'postcard_at'))
  }

  #sentTo() {
    return this.#withPostcards().filter((t) => t.to).reverse()
      .map((t) => `${t.to}（${this.#label(t, 'postcard_at')}）`)
  }

  #shelf(groups = this.#souvenirGroups()) {
    return groups.map((g) => {
      const where = g.place === 'dali' ? '挂在墙上·' : ''
      const base = this.#label(g.latestTrip, 'back')
      if (g.count === 0) {
        const who = g.giftedTo?.length ? g.giftedTo.join('、') : '家人'
        return `${g.name}（已送给${who}·${where}${base}）`
      }
      if (g.count > 1) {
        return `${g.name}（共 ${g.count} 件，第 ${g.tripNos.join('、')} 趟·${where}${base}）`
      }
      return `${g.name}（${where}${base}）`
    })
  }

  #giftLabels() {
    return (this.data.gifts ?? []).slice(-8).reverse().map((g) =>
      g.kind === 'share'
        ? `给${g.to}留了${g.item}（${dayText(g.at)}）`
        : `把${g.item}送给了${g.to}（${dayText(g.at)}）`)
  }

  /** Chronological / filtered《旅途手账》recollection entries across all trips & park strolls. */
  journal({ companion = '', season = '', place = '', includeStrolls = true, limit = 20 } = {}) {
    const rawComp = String(companion ?? '').trim()
    const soloOnly = /^(独自|一个人|自己|solo)$/i.test(rawComp)
    const compFilter = soloOnly ? '' : cleanCompanion(rawComp)
    const seasonMap = {
      春: 'spring', 春天: 'spring', 春季: 'spring', spring: 'spring',
      夏: 'summer', 夏天: 'summer', 夏季: 'summer', summer: 'summer',
      秋: 'autumn', 秋天: 'autumn', 秋季: 'autumn', autumn: 'autumn',
      冬: 'winter', 冬天: 'winter', 冬季: 'winter', winter: 'winter',
    }
    const seasonFilter = seasonMap[String(season ?? '').trim().toLowerCase()] ?? ''
    const qPlace = String(place ?? '').trim()
    const maxItems = Math.min(Math.max(Number(limit) || 20, 1), 60)

    const all = this.data.trips ?? []
    const longDone = all.filter((t) => t.home && !t.short_trip)
    const strollDone = all.filter((t) => t.home && t.short_trip)
    const visitedIds = [...new Set(longDone.map((t) => t.place))]
    const totalPlaces = Object.entries(this.places).filter(([id, p]) => !isShortTrip(id, p) && this.canGo(id)).length
    const companions = [...new Set(all.map((t) => t.companion).filter(Boolean))]

    const filtered = all.filter((t) => {
      if (!includeStrolls && t.short_trip) return false
      if (soloOnly && t.companion) return false
      if (compFilter && t.companion !== compFilter) return false
      const ts = t.season || seasonOf(Number(t.left || 0))
      if (seasonFilter && ts !== seasonFilter) return false
      if (qPlace) {
        const pObj = this.places[t.place] ?? {}
        const names = [t.place, pObj.name, pObj.short, pObj.name?.replace(/·/g, '')].filter(Boolean)
        if (!names.some((n) => n === qPlace || n.includes(qPlace) || qPlace.includes(n))) return false
      }
      return true
    })

    const entries = filtered.slice().reverse().slice(0, maxItems).map((t) => {
      const pObj = this.places[t.place] ?? {}
      const ts = t.season || seasonOf(Number(t.left || 0))
      return {
        tripNo: t.tripNo,
        ongoing: !t.home,
        short_trip: Boolean(t.short_trip),
        place: t.place,
        placeName: pObj.name ?? t.place,
        shortName: pObj.short ?? t.place,
        left: t.left,
        back: t.back,
        date: dayText(t.left),
        backDate: t.home ? dayText(t.back) : '',
        season: ts,
        weather: t.weather || tripWeather(t.place, ts),
        companion: t.companion || '',
        gear: (t.gear ?? []).map((id) => PACK_ITEMS[id]?.short ?? id),
        outfit: OUTFITS[t.outfit] ?? '',
        to: t.to || '',
        message: t.message || '',
        roadNote: t.roadNote || '',
        backNote: t.backNote || '',
        scenic: scenicNote(t.place, ts, pObj, t.left, this.specialDays),
        souvenir: t.souvenir || '',
        bonusSouvenir: Boolean(t.bonusSouvenir),
        gifted: t.gifted || '',
        find: t.find || '',
        bonusFind: t.bonusFind || '',
        photo: t.photo || '',
        photoPinned: Boolean(t.photoPinned),
        wishFulfilled: Boolean(t.wishFulfilled),
        reply: t.reply ? { from: t.reply.from || '家人', text: t.reply.text || '', day: t.reply.day || '' } : null,
      }
    })

    return {
      total_trips: all.length,
      long_trips: longDone.length,
      strolls: strollDone.length,
      visited_count: visitedIds.length,
      total_places: totalPlaces,
      companions,
      matched: filtered.length,
      entries,
      world_keepsakes_count: this.worldKeepsakes.count(),
      world_keepsakes: this.worldKeepsakes.list(maxItems),
    }
  }
}

export function homeRequest(home, frames) {
  const facts = (reply) => (reply && typeof reply.facts === 'object' && reply.facts) || {}
  return async (message, timeoutMs) => {
    if (message.op === 'photo') {
      let reply
      try { reply = await frames.request(message, timeoutMs) } catch { return { ok: false, why: 'closed', world: home.report() } }
      return { ...reply, world: home.report(facts(reply)) }
    }
    const known = await frames.request({ t: 'cmd', op: 'facts' }, 800).then(facts, () => ({}))
    home.rememberFacts(known)
    if (message.op === 'journal') {
      return { ok: true, why: '', journal: home.journal(message), world: home.report(known) }
    }
    const why = home.handle(message)
    return { ok: why === '', why, world: home.report(known) }
  }
}
