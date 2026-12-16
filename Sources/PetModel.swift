import ActivityKit
import Foundation

// MARK: - 表情

enum PetExpression: String, Codable, Hashable {
    case normal
    case happy
    case hungry
    case sleepy
    case excited
    case loved

    var lines: [String] {
        switch self {
        case .normal:
            return ["发会儿呆…", "岛上风有点大", "你还记得我吗", "嗯…"]
        case .happy:
            return ["今天心情不错", "嘿嘿", "刚才那一下好舒服", "嗯哼～"]
        case .hungry:
            return ["有点饿了…", "闻到饭味了", "肚子在叫", "想吃点甜的"]
        case .sleepy:
            return ["眼皮好重…", "让我眯一会儿", "困…", "哈啊——"]
        case .excited:
            return ["！刚才有什么在动", "转转转", "来点刺激的", "我醒了！"]
        case .loved:
            return ["最喜欢你了", "再摸一下啊", "你手好暖", "不要停"]
        }
    }

    var glyph: String {
        switch self {
        case .normal: return "·"
        case .happy: return "‿"
        case .hungry: return "!"
        case .sleepy: return "z"
        case .excited: return "*"
        case .loved: return "♥"
        }
    }
}

// MARK: - 装扮

enum Accessory: String, Codable, CaseIterable, Identifiable {
    case strawHat
    case sunglasses
    case scarf
    case bow
    case crown
    case halo

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .strawHat: return "小草帽"
        case .sunglasses: return "黑墨镜"
        case .scarf: return "红围巾"
        case .bow: return "蝴蝶结"
        case .crown: return "金皇冠"
        case .halo: return "天使环"
        }
    }

    var price: Int {
        switch self {
        case .strawHat: return 30
        case .sunglasses: return 40
        case .scarf: return 50
        case .bow: return 35
        case .crown: return 120
        case .halo: return 100
        }
    }

    var blurb: String {
        switch self {
        case .strawHat: return "像要去度假"
        case .sunglasses: return "瞬间变酷"
        case .scarf: return "冬天也不怕"
        case .bow: return "可爱加倍"
        case .crown: return "自己给自己加冕"
        case .halo: return "看起来有点像天使"
        }
    }

    var icon: String {
        switch self {
        case .strawHat: return "graduationcap.fill"
        case .sunglasses: return "eyeglasses"
        case .scarf: return "snowflake"
        case .bow: return "gift.fill"
        case .crown: return "crown.fill"
        case .halo: return "circle.dashed"
        }
    }

    static func from(_ raw: String?) -> Accessory? {
        guard let raw = raw else { return nil }
        return Accessory(rawValue: raw)
    }

    /// 佩戴部位：同一部位只能戴一件，不同部位可以一起戴
    var slot: AccessorySlot {
        switch self {
        case .strawHat, .crown: return .head
        case .sunglasses: return .eyes
        case .scarf, .bow: return .neck
        case .halo: return .halo
        }
    }

    var slotTitle: String {
        switch slot {
        case .head: return "头饰"
        case .eyes: return "眼镜"
        case .neck: return "颈部"
        case .halo: return "光环"
        }
    }
}

enum AccessorySlot: String {
    case head, eyes, neck, halo
}

// MARK: - 日记

struct DiaryEntry: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var text: String
    var icon: String
}

// MARK: - 实时活动属性

struct PetAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var name: String
        var hunger: Int
        var mood: Int
        var bond: Int
        var level: Int
        var days: Int
        var totalFed: Int
        var totalPets: Int
        var expressionRaw: String
        var word: String
        var lastEventAt: Date
        var speciesRaw: String
        var stage: Int
        var hungryAt: Date
        /// 灵动岛紧凑态宽度档位：0 标准 · 1 加宽 · 2 超宽
        var compactStyle: Int? = nil
        /// 刚刚做了动作时，灵动岛上冒出来的小表情（🍖💛🎾…）
        var reaction: String? = nil

        var expression: PetExpression {
            PetExpression(rawValue: expressionRaw) ?? .normal
        }

        var species: PetSpecies {
            PetSpecies.from(speciesRaw)
        }

        var stageName: String {
            let names = species.stageNames
            return names[max(0, min(names.count - 1, stage))]
        }

        var levelName: String { PetAttributes.levelName(level) }

        var bondRatio: Double { max(0, min(1, Double(bond) / 100.0)) }
    }

    var startedAt: Date

    static func levelName(_ lv: Int) -> String {
        switch lv {
        case ..<1: return "煤渣"
        case 1: return "煤渣"
        case 2, 3: return "小煤球"
        case 4, 5: return "煤球仔"
        case 6...8: return "煤球精"
        case 9...12: return "老煤球"
        default: return "煤球祖宗"
        }
    }

    static func level(fed: Int, pets: Int, days: Int, trains: Int = 0) -> Int {
        let score = Double(fed) + Double(pets) * 0.5 + Double(trains) * 1.5 + Double(days) * 2.0
        let lv = 1 + Int(sqrt(max(0, score) / 4.0))
        return min(lv, 30)
    }

    static func progressToNextLevel(fed: Int, pets: Int, days: Int, trains: Int = 0) -> Double {
        let score = Double(fed) + Double(pets) * 0.5 + Double(trains) * 1.5 + Double(days) * 2.0
        let cur = Double(PetAttributes.level(fed: fed, pets: pets, days: days, trains: trains))
        let curStart = pow(cur - 1, 2) * 4.0
        let nextStart = pow(cur, 2) * 4.0
        let span = max(1.0, nextStart - curStart)
        return max(0, min(1, (score - curStart) / span))
    }
}

// MARK: - 存档

struct PetState: Codable {
    var name: String = "煤球"
    var speciesRaw: String = PetSpecies.coal.rawValue
    var bornAt: Date = Date()

    // 五项状态
    var hunger: Double = 82
    var mood: Double = 78
    var bond: Double = 4
    var cleanliness: Double = 80
    var energy: Double = 85

    // 资产
    var coins: Int = 0

    // 统计
    var totalFed: Int = 0
    var totalPets: Int = 0
    var totalPlayed: Int = 0
    var totalBaths: Int = 0
    var totalSleeps: Int = 0
    var totalTrains: Int = 0
    var totalChats: Int = 0
    var totalDances: Int = 0
    var totalReads: Int = 0

    // 装扮（可以同时戴多件，同部位互斥）
    var ownedAccessories: [String] = []
    var equippedAccessory: String?      // 旧版单件字段，仅用于读档迁移
    var equippedAccessories: [String] = []

    // 时间戳
    var lastTick: Date = Date()
    var lastFedAt: Date = .distantPast
    var lastPetAt: Date = .distantPast
    var lastPlayedAt: Date = .distantPast
    var lastBathAt: Date = .distantPast
    var lastSleepAt: Date = .distantPast
    var lastTrainAt: Date = .distantPast
    var lastChatAt: Date = .distantPast
    var lastDanceAt: Date = .distantPast
    var lastReadAt: Date = .distantPast

    // 其他
    var wordSeed: Int = 0
    var diary: [DiaryEntry] = []

    // 任务与成就
    var questDay: String = ""
    var questProgress: [String: Int] = [:]
    var questClaimed: [String] = []
    var achievements: [String] = []

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "煤球"
        speciesRaw = try c.decodeIfPresent(String.self, forKey: .speciesRaw) ?? PetSpecies.coal.rawValue
        bornAt = try c.decodeIfPresent(Date.self, forKey: .bornAt) ?? Date()
        hunger = try c.decodeIfPresent(Double.self, forKey: .hunger) ?? 82
        mood = try c.decodeIfPresent(Double.self, forKey: .mood) ?? 78
        bond = try c.decodeIfPresent(Double.self, forKey: .bond) ?? 4
        cleanliness = try c.decodeIfPresent(Double.self, forKey: .cleanliness) ?? 80
        energy = try c.decodeIfPresent(Double.self, forKey: .energy) ?? 85
        coins = try c.decodeIfPresent(Int.self, forKey: .coins) ?? 0
        totalFed = try c.decodeIfPresent(Int.self, forKey: .totalFed) ?? 0
        totalPets = try c.decodeIfPresent(Int.self, forKey: .totalPets) ?? 0
        totalPlayed = try c.decodeIfPresent(Int.self, forKey: .totalPlayed) ?? 0
        totalBaths = try c.decodeIfPresent(Int.self, forKey: .totalBaths) ?? 0
        totalSleeps = try c.decodeIfPresent(Int.self, forKey: .totalSleeps) ?? 0
        totalTrains = try c.decodeIfPresent(Int.self, forKey: .totalTrains) ?? 0
        totalChats = try c.decodeIfPresent(Int.self, forKey: .totalChats) ?? 0
        totalDances = try c.decodeIfPresent(Int.self, forKey: .totalDances) ?? 0
        totalReads = try c.decodeIfPresent(Int.self, forKey: .totalReads) ?? 0
        ownedAccessories = try c.decodeIfPresent([String].self, forKey: .ownedAccessories) ?? []
        equippedAccessory = try c.decodeIfPresent(String.self, forKey: .equippedAccessory)
        equippedAccessories = try c.decodeIfPresent([String].self, forKey: .equippedAccessories) ?? []
        if equippedAccessories.isEmpty, let old = equippedAccessory {
            equippedAccessories = [old]
        }
        equippedAccessory = nil
        lastTick = try c.decodeIfPresent(Date.self, forKey: .lastTick) ?? Date()
        lastFedAt = try c.decodeIfPresent(Date.self, forKey: .lastFedAt) ?? .distantPast
        lastPetAt = try c.decodeIfPresent(Date.self, forKey: .lastPetAt) ?? .distantPast
        lastPlayedAt = try c.decodeIfPresent(Date.self, forKey: .lastPlayedAt) ?? .distantPast
        lastBathAt = try c.decodeIfPresent(Date.self, forKey: .lastBathAt) ?? .distantPast
        lastSleepAt = try c.decodeIfPresent(Date.self, forKey: .lastSleepAt) ?? .distantPast
        lastTrainAt = try c.decodeIfPresent(Date.self, forKey: .lastTrainAt) ?? .distantPast
        lastChatAt = try c.decodeIfPresent(Date.self, forKey: .lastChatAt) ?? .distantPast
        lastDanceAt = try c.decodeIfPresent(Date.self, forKey: .lastDanceAt) ?? .distantPast
        lastReadAt = try c.decodeIfPresent(Date.self, forKey: .lastReadAt) ?? .distantPast
        wordSeed = try c.decodeIfPresent(Int.self, forKey: .wordSeed) ?? 0
        diary = try c.decodeIfPresent([DiaryEntry].self, forKey: .diary) ?? []
        questDay = try c.decodeIfPresent(String.self, forKey: .questDay) ?? ""
        questProgress = try c.decodeIfPresent([String: Int].self, forKey: .questProgress) ?? [:]
        questClaimed = try c.decodeIfPresent([String].self, forKey: .questClaimed) ?? []
        achievements = try c.decodeIfPresent([String].self, forKey: .achievements) ?? []
    }

    // MARK: 派生

    var days: Int {
        let d = Calendar.current.dateComponents([.day], from: bornAt, to: Date()).day ?? 0
        return max(1, d + 1)
    }

    var level: Int {
        PetAttributes.level(fed: totalFed, pets: totalPets, days: days, trains: totalTrains)
    }

    var levelName: String { PetAttributes.levelName(level) }

    var species: PetSpecies { PetSpecies.from(speciesRaw) }

    var stage: Int { petStage(level: level) }

    var stageName: String {
        let names = species.stageNames
        return names[max(0, min(names.count - 1, stage))]
    }

    var stageTitle: String { petStageTitle(stage) }

    var nextStageName: String? {
        guard stage < petStageTitles.count - 1 else { return nil }
        let names = species.stageNames
        return names[min(names.count - 1, stage + 1)]
    }

    var levelsToNextStage: Int {
        guard stage < petStageThresholds.count - 1 else { return 0 }
        return max(0, petStageThresholds[min(stage + 1, petStageThresholds.count - 1)] - level)
    }

    var equippedList: [Accessory] {
        equippedAccessories.compactMap { Accessory(rawValue: $0) }
    }

    var bondTitle: String {
        if bond >= 85 { return "灵魂伙伴" }
        if bond >= 65 { return "死党" }
        if bond >= 45 { return "好朋友" }
        if bond >= 25 { return "熟人" }
        return "刚认识"
    }

    var overall: Double {
        (hunger + mood + bond + cleanliness + energy) / 5.0
    }

    // MARK: 时间流逝

    mutating func catchUp(now: Date = Date()) {
        let dt = now.timeIntervalSince(lastTick)
        guard dt > 0 else { lastTick = now; return }
        let hours = dt / 3600.0

        hunger -= hours * 9.0
        cleanliness -= hours * 3.2
        energy -= hours * 4.6

        if hunger < 30 { mood -= hours * 7.0 }
        else if hunger > 70 { mood += hours * 1.2 }
        if cleanliness < 30 { mood -= hours * 2.2 }
        if energy < 20 { mood -= hours * 1.6 }

        if dt > 3600 * 20 {
            bond -= min(6.0, hours * 0.35)
        }

        hunger = clamp(hunger)
        mood = clamp(mood)
        bond = clamp(bond)
        cleanliness = clamp(cleanliness)
        energy = clamp(energy)
        lastTick = now
    }

    private func clamp(_ v: Double) -> Double {
        max(0, min(100, v))
    }

    // MARK: 动作

    mutating func feed(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastFedAt) > 15 else { return false }
        catchUp(now: now)
        hunger = clamp(hunger + 26)
        mood = clamp(mood + 5)
        bond = clamp(bond + 1.6)
        energy = clamp(energy + 2)
        totalFed += 1
        lastFedAt = now
        coins += 2
        wordSeed += 1
        addDiary("吃了顿饱饭", "fork.knife", now: now)
        return true
    }

    mutating func petHead(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastPetAt) > 3 else { return false }
        catchUp(now: now)
        mood = clamp(mood + 4.5)
        bond = clamp(bond + 0.7)
        totalPets += 1
        lastPetAt = now
        coins += 1
        wordSeed += 1
        return true
    }

    mutating func play(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastPlayedAt) > 12 else { return false }
        catchUp(now: now)
        guard energy > 10 else { return false }
        mood = clamp(mood + 13)
        bond = clamp(bond + 1.3)
        energy = clamp(energy - 11)
        cleanliness = clamp(cleanliness - 4)
        totalPlayed += 1
        lastPlayedAt = now
        coins += 3
        wordSeed += 1
        addDiary("追着玩具跑了半天", "tennisball.fill", now: now)
        return true
    }

    mutating func bath(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastBathAt) > 45 else { return false }
        catchUp(now: now)
        cleanliness = clamp(cleanliness + 42)
        mood = clamp(mood + 3)
        energy = clamp(energy - 4)
        totalBaths += 1
        lastBathAt = now
        coins += 3
        wordSeed += 1
        addDiary("洗了个澡，浑身发亮", "drop.fill", now: now)
        return true
    }

    mutating func sleep(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastSleepAt) > 90 else { return false }
        catchUp(now: now)
        energy = clamp(energy + 52)
        hunger = clamp(hunger - 3)
        totalSleeps += 1
        lastSleepAt = now
        coins += 2
        wordSeed += 1
        addDiary("睡了一觉，梦里在吃烤红薯", "moon.zzz.fill", now: now)
        return true
    }

    mutating func train(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastTrainAt) > 30 else { return false }
        guard energy > 14 else { return false }
        catchUp(now: now)
        energy = clamp(energy - 14)
        mood = clamp(mood + 4)
        bond = clamp(bond + 1.4)
        totalTrains += 1
        lastTrainAt = now
        coins += 2
        wordSeed += 1
        addDiary("练了一会儿力气，变壮了一点点", "bolt.fill", now: now)
        return true
    }

    mutating func chat(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastChatAt) > 4 else { return false }
        catchUp(now: now)
        mood = clamp(mood + 2.2)
        bond = clamp(bond + 0.5)
        totalChats += 1
        lastChatAt = now
        wordSeed += 1
        return true
    }

    mutating func dance(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastDanceAt) > 25 else { return false }
        guard energy > 10 else { return false }
        catchUp(now: now)
        energy = clamp(energy - 9)
        mood = clamp(mood + 11)
        bond = clamp(bond + 1.0)
        cleanliness = clamp(cleanliness - 2)
        totalDances += 1
        lastDanceAt = now
        coins += 2
        wordSeed += 1
        addDiary("跟着节拍扭了半天", "music.note", now: now)
        return true
    }

    mutating func read(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastReadAt) > 40 else { return false }
        guard energy > 8 else { return false }
        catchUp(now: now)
        energy = clamp(energy - 7)
        mood = clamp(mood + 5)
        bond = clamp(bond + 0.8)
        totalReads += 1
        lastReadAt = now
        coins += 2
        wordSeed += 1
        addDiary("安静地看了一会儿书", "book.fill", now: now)
        return true
    }

    mutating func addDiary(_ text: String, _ icon: String, now: Date = Date()) {
        diary.insert(DiaryEntry(date: now, text: text, icon: icon), at: 0)
        if diary.count > 30 {
            diary = Array(diary.prefix(30))
        }
    }

    // MARK: 表情与台词

    func expression(now: Date = Date()) -> PetExpression {
        let sincePet = now.timeIntervalSince(lastPetAt)
        let sinceFeed = now.timeIntervalSince(lastFedAt)
        let sincePlay = now.timeIntervalSince(lastPlayedAt)
        let sinceBath = now.timeIntervalSince(lastBathAt)
        if sincePet < 2.4 { return .loved }
        if sincePlay < 3.0 { return .excited }
        if sinceFeed < 2.4 { return .excited }
        if sinceBath < 2.6 { return .happy }
        if hunger < 22 { return .hungry }
        if energy < 18 { return .sleepy }
        let hour = Calendar.current.component(.hour, from: now)
        if (hour >= 0 && hour < 6) && mood < 70 { return .sleepy }
        if mood > 78 { return .happy }
        return .normal
    }

    func word(now: Date = Date()) -> String {
        let e = expression(now: now)
        let lines = e.lines
        let slot = Int(now.timeIntervalSince1970 / 240)
        let idx = abs((slot &+ wordSeed) % lines.count)
        return lines[idx]
    }

    // MARK: 快照

    func snapshot(now: Date = Date(), reaction: String? = nil) -> PetAttributes.ContentState {
        PetAttributes.ContentState(
            name: name,
            hunger: Int(hunger.rounded()),
            mood: Int(mood.rounded()),
            bond: Int(bond.rounded()),
            level: level,
            days: days,
            totalFed: totalFed,
            totalPets: totalPets,
            expressionRaw: expression(now: now).rawValue,
            word: word(now: now),
            lastEventAt: lastPetAt > lastFedAt ? lastPetAt : lastFedAt,
            speciesRaw: speciesRaw,
            stage: stage,
            hungryAt: now.addingTimeInterval(max(0, hunger) / 9.0 * 3600.0),
            compactStyle: UserDefaults.standard.object(forKey: "coal_compact_style") as? Int ?? 1,
            reaction: reaction
        )
    }
}

// MARK: - 每日任务

struct DailyQuest: Identifiable {
    var id: String
    var title: String
    var target: Int
    var reward: Int
    var icon: String

    static let all: [DailyQuest] = [
        DailyQuest(id: "feed", title: "喂它 3 次", target: 3, reward: 15, icon: "fork.knife"),
        DailyQuest(id: "pet", title: "摸它 10 次", target: 10, reward: 10, icon: "hand.tap.fill"),
        DailyQuest(id: "play", title: "逗它玩 2 次", target: 2, reward: 15, icon: "tennisball.fill"),
        DailyQuest(id: "train", title: "训练 2 次", target: 2, reward: 15, icon: "bolt.fill"),
        DailyQuest(id: "chat", title: "和它聊天 3 次", target: 3, reward: 10, icon: "bubble.left.fill"),
    ]
}

// MARK: - 成就

struct Achievement: Identifiable {
    var id: String
    var title: String
    var detail: String
    var icon: String
    var check: (PetState) -> Bool

    static let all: [Achievement] = [
        Achievement(id: "first_feed", title: "第一口饭", detail: "喂它一次",
                    icon: "fork.knife", check: { $0.totalFed >= 1 }),
        Achievement(id: "first_pet", title: "第一次摸头", detail: "摸摸它",
                    icon: "hand.tap.fill", check: { $0.totalPets >= 1 }),
        Achievement(id: "first_play", title: "玩起来", detail: "逗它玩一次",
                    icon: "tennisball.fill", check: { $0.totalPlayed >= 1 }),
        Achievement(id: "fed_10", title: "投喂员", detail: "喂食 10 次",
                    icon: "takeoutbag.and.cup.and.straw.fill", check: { $0.totalFed >= 10 }),
        Achievement(id: "fed_50", title: "米其林", detail: "喂食 50 次",
                    icon: "crown.fill", check: { $0.totalFed >= 50 }),
        Achievement(id: "pet_100", title: "撸猫大师", detail: "摸头 100 次",
                    icon: "heart.fill", check: { $0.totalPets >= 100 }),
        Achievement(id: "day_3", title: "三天之约", detail: "陪伴 3 天",
                    icon: "calendar", check: { $0.days >= 3 }),
        Achievement(id: "day_7", title: "一周啦", detail: "陪伴 7 天",
                    icon: "calendar.badge.clock", check: { $0.days >= 7 }),
        Achievement(id: "lv_5", title: "长大了一点", detail: "升到 Lv.5",
                    icon: "arrow.up.circle.fill", check: { $0.level >= 5 }),
        Achievement(id: "lv_10", title: "完全体之路", detail: "升到 Lv.10",
                    icon: "sparkles", check: { $0.level >= 10 }),
        Achievement(id: "stage_1", title: "第一次进化", detail: "进化到成长期",
                    icon: "arrow.up.circle.fill", check: { $0.stage >= 1 }),
        Achievement(id: "stage_2", title: "成熟期", detail: "进化到成熟期",
                    icon: "flame.fill", check: { $0.stage >= 2 }),
        Achievement(id: "stage_3", title: "完全体", detail: "进化到完全体",
                    icon: "bolt.fill", check: { $0.stage >= 3 }),
        Achievement(id: "stage_4", title: "究极进化", detail: "进化到究极体",
                    icon: "crown.fill", check: { $0.stage >= 4 }),
        Achievement(id: "train_10", title: "训练狂", detail: "训练 10 次",
                    icon: "figure.walk", check: { $0.totalTrains >= 10 }),
        Achievement(id: "dance_10", title: "舞王", detail: "跳舞 10 次",
                    icon: "music.note", check: { $0.totalDances >= 10 }),
        Achievement(id: "rich", title: "小富翁", detail: "攒够 100 金币",
                    icon: "dollarsign.circle.fill", check: { $0.coins >= 100 }),
        Achievement(id: "clean_10", title: "爱干净", detail: "洗澡 10 次",
                    icon: "drop.fill", check: { $0.totalBaths >= 10 }),
    ]
}
