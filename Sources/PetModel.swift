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

    /// 默认台词（App 会优先用 ContentState.word）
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

    /// 灵动岛右侧的小标记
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
        /// 按当前饱食度推算出的"饿到 0"的时刻，用于灵动岛上的自动倒计时
        var hungryAt: Date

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

        /// 0…1，喂食条进度
        var bondRatio: Double { max(0, min(1, Double(bond) / 100.0)) }
    }

    var startedAt: Date

    // MARK: 等级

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

    /// 亲密度 → 等级
    static func level(fed: Int, pets: Int, days: Int) -> Int {
        let score = Double(fed) + Double(pets) * 0.5 + Double(days) * 2.0
        let lv = 1 + Int(sqrt(max(0, score) / 4.0))
        return min(lv, 30)
    }

    /// 喂多少才到下一级（进度用）
    static func progressToNextLevel(fed: Int, pets: Int, days: Int) -> Double {
        let score = Double(fed) + Double(pets) * 0.5 + Double(days) * 2.0
        let cur = Double(PetAttributes.level(fed: fed, pets: pets, days: days))
        let curStart = pow(cur - 1, 2) * 4.0
        let nextStart = pow(cur, 2) * 4.0
        let span = max(1.0, nextStart - curStart)
        return max(0, min(1, (score - curStart) / span))
    }
}

// MARK: - 本地存档

struct PetState: Codable {
    var name: String = "煤球"
    var speciesRaw: String = PetSpecies.coal.rawValue
    var bornAt: Date = Date()
    var hunger: Double = 82
    var mood: Double = 78
    var bond: Double = 4
    var totalFed: Int = 0
    var totalPets: Int = 0
    var lastTick: Date = Date()
    var lastFedAt: Date = .distantPast
    var lastPetAt: Date = .distantPast
    /// 记录上一次触发"刚发生的事"用于台词，避免每 2 秒换一句
    var wordSeed: Int = 0

    init() {}

    /// 手写解码：老版本存档没有 speciesRaw，缺字段就用默认值，别让用户丢档
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "煤球"
        speciesRaw = try c.decodeIfPresent(String.self, forKey: .speciesRaw) ?? PetSpecies.coal.rawValue
        bornAt = try c.decodeIfPresent(Date.self, forKey: .bornAt) ?? Date()
        hunger = try c.decodeIfPresent(Double.self, forKey: .hunger) ?? 82
        mood = try c.decodeIfPresent(Double.self, forKey: .mood) ?? 78
        bond = try c.decodeIfPresent(Double.self, forKey: .bond) ?? 4
        totalFed = try c.decodeIfPresent(Int.self, forKey: .totalFed) ?? 0
        totalPets = try c.decodeIfPresent(Int.self, forKey: .totalPets) ?? 0
        lastTick = try c.decodeIfPresent(Date.self, forKey: .lastTick) ?? Date()
        lastFedAt = try c.decodeIfPresent(Date.self, forKey: .lastFedAt) ?? .distantPast
        lastPetAt = try c.decodeIfPresent(Date.self, forKey: .lastPetAt) ?? .distantPast
        wordSeed = try c.decodeIfPresent(Int.self, forKey: .wordSeed) ?? 0
    }

    var days: Int {
        let d = Calendar.current.dateComponents([.day], from: bornAt, to: Date()).day ?? 0
        return max(1, d + 1)
    }

    var level: Int {
        PetAttributes.level(fed: totalFed, pets: totalPets, days: days)
    }

    var levelName: String {
        PetAttributes.levelName(level)
    }

    var species: PetSpecies {
        PetSpecies.from(speciesRaw)
    }

    var stage: Int {
        petStage(level: level)
    }

    var stageName: String {
        let names = species.stageNames
        return names[max(0, min(names.count - 1, stage))]
    }

    /// 距离下一阶段还差多少级
    var levelsToNextStage: Int {
        if stage >= 2 { return 0 }
        return (stage == 0 ? 4 : 9) - level
    }

    // MARK: 时间流逝

    /// 按真实时间推演状态（每次读取前调用）
    mutating func catchUp(now: Date = Date()) {
        let dt = now.timeIntervalSince(lastTick)
        guard dt > 0 else { lastTick = now; return }
        let hours = dt / 3600.0

        // 每小时饿 9 点；12 小时左右见底
        hunger -= hours * 9.0

        if hunger < 30 {
            // 饿了会闹脾气
            mood -= hours * 7.0
        } else if hunger > 70 {
            mood += hours * 1.2
        }
        // 长时间没人理，亲密度缓慢回落
        if dt > 3600 * 20 {
            bond -= min(6.0, hours * 0.35)
        }

        hunger = max(0, min(100, hunger))
        mood = max(0, min(100, mood))
        bond = max(0, min(100, bond))
        lastTick = now
    }

    // MARK: 互动

    mutating func feed(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastFedAt) > 20 else { return false }
        catchUp(now: now)
        hunger = min(100, hunger + 26)
        mood = min(100, mood + 5)
        bond = min(100, bond + 1.6)
        totalFed += 1
        lastFedAt = now
        wordSeed += 1
        return true
    }

    mutating func petHead(now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(lastPetAt) > 3 else { return false }
        catchUp(now: now)
        mood = min(100, mood + 4.5)
        bond = min(100, bond + 0.7)
        totalPets += 1
        lastPetAt = now
        wordSeed += 1
        return true
    }

    // MARK: 表情与台词

    func expression(now: Date = Date()) -> PetExpression {
        let sincePet = now.timeIntervalSince(lastPetAt)
        let sinceFeed = now.timeIntervalSince(lastFedAt)
        if sincePet < 2.4 { return .loved }
        if sinceFeed < 2.4 { return .excited }
        if hunger < 22 { return .hungry }
        let hour = Calendar.current.component(.hour, from: now)
        if (hour >= 0 && hour < 6) && mood < 70 { return .sleepy }
        if mood > 78 { return .happy }
        return .normal
    }

    func word(now: Date = Date()) -> String {
        let e = expression(now: now)
        let lines = e.lines
        // 低频变化：每 4 分钟换一句
        let slot = Int(now.timeIntervalSince1970 / 240)
        let idx = abs((slot &+ wordSeed) % lines.count)
        return lines[idx]
    }

    // MARK: 转成灵动岛用的快照

    func snapshot(now: Date = Date()) -> PetAttributes.ContentState {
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
            hungryAt: now.addingTimeInterval(max(0, hunger) / 9.0 * 3600.0)
        )
    }
}
