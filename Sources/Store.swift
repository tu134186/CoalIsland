import ActivityKit
import Combine
import Foundation

/// 一次进化的信息（供进化仪式页面用）
struct EvolutionEvent: Identifiable, Equatable {
    let id = UUID()
    var fromStage: Int
    var toStage: Int
    var fromName: String
    var toName: String
}

/// 全局宠物仓：存档 + 实时活动 + 任务 + 成就 + 商店
final class PetStore: ObservableObject {
    static let shared = PetStore()

    @Published var pet: PetState
    @Published var liveRunning = false
    @Published var liveAllowed = true
    @Published var toast: String?

    private var reactionEmoji: String?
    private var reactionUntil: Date = .distantPast

    private var activeReaction: String? {
        if let r = reactionEmoji, Date() < reactionUntil { return r }
        return nil
    }
    @Published var evolutionNotice: String?
    @Published var evolutionEvent: EvolutionEvent?
    @Published var achievementPopup: String?
    @Published var now = Date()
    @Published var chosen = false

    var autoLive: Bool {
        get { UserDefaults.standard.bool(forKey: "coal_auto_live") }
        set { UserDefaults.standard.set(newValue, forKey: "coal_auto_live") }
    }

    /// 灵动岛紧凑态宽度：0 标准 · 1 加宽 · 2 超宽
    var compactStyle: Int {
        get { UserDefaults.standard.object(forKey: "coal_compact_style") as? Int ?? 1 }
        set {
            guard newValue != compactStyle else { return }
            UserDefaults.standard.set(newValue, forKey: "coal_compact_style")
            objectWillChange.send()
            let names = ["标准", "加宽", "超宽"]
            toast = "岛宽度 → \(names[max(0, min(2, newValue))])"
            restartLive()
        }
    }

    /// 灵动岛的紧凑布局在活动创建那一刻就算好并缓存，单纯 update(state) 不会重排尺寸。
    /// 所以切宽度档位必须把活动重建一次，新布局才会生效。
    func restartLive() {
        guard liveRunning else { return }
        for old in Activity<PetAttributes>.activities {
            Task { await old.end(dismissalPolicy: .immediate) }
        }
        activity = nil
        liveRunning = false
        lastPushedKey = ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.startLive(silent: true)
        }
    }

    private var activity: Activity<PetAttributes>?
    private let saveKey = "coal_pet_state_v1"
    private var lastSavedAt = Date()
    private var lastPushedKey = ""
    private var lastStage = 0

    private init() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let decoded = try? JSONDecoder().decode(PetState.self, from: data) {
            pet = decoded
            chosen = true
        } else {
            pet = PetState()
            chosen = false
        }
        pet.catchUp()
        lastStage = pet.stage
        resetDailyIfNeeded()
        syncExisting()
        liveAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
    }

    // MARK: - 存档

    func save() {
        if let data = try? JSONEncoder().encode(pet) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
        lastSavedAt = Date()
    }

    // MARK: - 定时推进

    func tick() {
        pet.catchUp()
        now = Date()

        if pet.stage > lastStage {
            let from = lastStage
            let to = pet.stage
            lastStage = to
            let names = pet.species.stageNames
            let fn = names[max(0, min(names.count - 1, from))]
            let tn = names[max(0, min(names.count - 1, to))]
            evolutionEvent = EvolutionEvent(fromStage: from, toStage: to, fromName: fn, toName: tn)
            evolutionNotice = "进化 · \(petStageTitle(to)) · \(tn)"
            Haptics.success()
            save()
            pushIfChanged(force: true)
        }

        resetDailyIfNeeded()
        checkAchievements()

        if Date().timeIntervalSince(lastSavedAt) > 45 {
            save()
        }
        if reactionEmoji != nil && Date() >= reactionUntil {
            reactionEmoji = nil
            pushIfChanged(force: true)
        } else {
            pushIfChanged()
        }
    }

    // MARK: - 每日任务

    func resetDailyIfNeeded() {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        let today = f.string(from: Date())
        if pet.questDay != today {
            pet.questDay = today
            pet.questProgress = [:]
            pet.questClaimed = []
            save()
        }
    }

    private func recordQuest(_ id: String) {
        let cur = pet.questProgress[id] ?? 0
        pet.questProgress[id] = cur + 1
    }

    func questCount(_ q: DailyQuest) -> Int {
        min(pet.questProgress[q.id] ?? 0, q.target)
    }

    func questDone(_ q: DailyQuest) -> Bool {
        (pet.questProgress[q.id] ?? 0) >= q.target
    }

    func questClaimed(_ q: DailyQuest) -> Bool {
        pet.questClaimed.contains(q.id)
    }

    func claimQuest(_ q: DailyQuest) {
        guard questDone(q), !questClaimed(q) else { return }
        pet.questClaimed.append(q.id)
        pet.coins += q.reward
        pet.addDiary("完成了任务「\(q.title)」，赚了 \(q.reward) 金币", "checkmark.seal.fill")
        save()
        Haptics.success()
        toast = "+\(q.reward) 金币"
    }

    // MARK: - 成就

    func checkAchievements() {
        for a in Achievement.all where !pet.achievements.contains(a.id) {
            if a.check(pet) {
                pet.achievements.append(a.id)
                pet.coins += 10
                pet.addDiary("解锁成就「\(a.title)」", "trophy.fill")
                achievementPopup = "成就解锁 · \(a.title)"
                Haptics.success()
                save()
            }
        }
    }

    // MARK: - 商店

    func owns(_ a: Accessory) -> Bool {
        pet.ownedAccessories.contains(a.rawValue)
    }

    func isEquipped(_ a: Accessory) -> Bool {
        pet.equippedAccessories.contains(a.rawValue)
    }

    func buy(_ a: Accessory) {
        guard !owns(a) else { return }
        guard pet.coins >= a.price else {
            toast = "金币不够，还差 \(a.price - pet.coins)"
            return
        }
        pet.coins -= a.price
        pet.ownedAccessories.append(a.rawValue)
        // 自动戴上：同部位先摘掉旧的
        for old in pet.equippedList where old.slot == a.slot && old != a {
            pet.equippedAccessories.removeAll { $0 == old.rawValue }
        }
        if !pet.equippedAccessories.contains(a.rawValue) {
            pet.equippedAccessories.append(a.rawValue)
        }
        pet.addDiary("买了一件「\(a.displayName)」并戴上了", "bag.fill")
        save()
        Haptics.success()
        toast = "买到了 · \(a.displayName)"
        pushIfChanged(force: true)
    }

    func equip(_ a: Accessory?) {
        if let a = a {
            guard owns(a) else { return }
            if let i = pet.equippedAccessories.firstIndex(of: a.rawValue) {
                pet.equippedAccessories.remove(at: i)
                toast = "摘下了 · \(a.displayName)"
            } else {
                // 同部位只能戴一件，其它部位可以一起戴
                for old in pet.equippedList where old.slot == a.slot {
                    pet.equippedAccessories.removeAll { $0 == old.rawValue }
                }
                pet.equippedAccessories.append(a.rawValue)
                toast = "戴上了 · \(a.displayName)"
                Haptics.tap(strong: false)
            }
        } else {
            pet.equippedAccessories = []
        }
        save()
        pushIfChanged(force: true)
    }

    // MARK: - 选宠

    func choose(_ species: PetSpecies) {
        var fresh = PetState()
        fresh.speciesRaw = species.rawValue
        fresh.name = species.defaultName
        fresh.coins = 20
        fresh.addDiary("来到了煤球岛", "sparkles")
        pet = fresh
        chosen = true
        lastStage = 0
        save()
        checkAchievements()
        pushIfChanged(force: true)
    }

    // MARK: - 互动

    func feed() {
        guard pet.feed() else {
            toast = "它嘴里还塞着呢"
            return
        }
        afterAction(quest: "feed", hapticStrong: true, reaction: "🍖")
    }

    func headpat() {
        guard pet.petHead() else { return }
        afterAction(quest: "pet", hapticStrong: false, reaction: "💛")
    }

    func play() {
        guard pet.energy > 10 else {
            toast = "它累坏了，先让它睡会儿"
            return
        }
        guard pet.play() else {
            toast = "刚玩过，喘口气"
            return
        }
        afterAction(quest: "play", hapticStrong: true, reaction: "🎾")
    }

    func bath() {
        guard pet.bath() else {
            toast = "刚洗过，不用天天洗"
            return
        }
        afterAction(quest: nil, hapticStrong: true, reaction: "🛁")
    }

    func sleep() {
        guard pet.sleep() else {
            toast = "它还不困"
            return
        }
        afterAction(quest: nil, hapticStrong: false, reaction: "😴")
    }

    func train() {
        guard pet.energy > 14 else {
            toast = "太累了，先让它歇会儿"
            return
        }
        guard pet.train() else {
            toast = "刚练过，歇 30 秒再来"
            return
        }
        afterAction(quest: "train", hapticStrong: true, reaction: "💪")
    }

    func chat() {
        guard pet.chat() else { return }
        afterAction(quest: "chat", hapticStrong: false, reaction: "💬")
        toast = pet.word(now: Date())
    }

    func dance() {
        guard pet.energy > 10 else {
            toast = "跳不动了，先歇会儿"
            return
        }
        guard pet.dance() else {
            toast = "刚跳完，喘口气"
            return
        }
        afterAction(quest: nil, hapticStrong: true, reaction: "🎵")
    }

    func read() {
        guard pet.energy > 8 else {
            toast = "困得看书都在打瞌睡"
            return
        }
        guard pet.read() else {
            toast = "刚看过书，让眼睛歇会儿"
            return
        }
        afterAction(quest: nil, hapticStrong: false, reaction: "📖")
    }

    private func afterAction(quest: String?, hapticStrong: Bool, reaction: String? = nil) {
        if let r = reaction {
            reactionEmoji = r
            reactionUntil = Date().addingTimeInterval(3.5)
        }
        if let q = quest { recordQuest(q) }
        save()
        checkAchievements()
        pushIfChanged(force: true)
        if hapticStrong { Haptics.tap(strong: true) } else { Haptics.tap(strong: false) }
    }

    // MARK: - 快照推送

    private func fingerprint(_ s: PetAttributes.ContentState) -> String {
        "\(s.hunger)|\(s.mood)|\(s.bond)|\(s.level)|\(s.expressionRaw)|\(s.word)|\(s.reaction ?? "")"
    }

    func pushIfChanged(force: Bool = false) {
        guard let act = activity, act.activityState == .active else { return }
        let snap = pet.snapshot(reaction: activeReaction)
        let fp = fingerprint(snap)
        if !force && fp == lastPushedKey { return }
        lastPushedKey = fp
        Task {
            await act.update(using: snap)
        }
    }

    // MARK: - 实时活动

    func syncExisting() {
        let alive = Activity<PetAttributes>.activities.filter { $0.activityState == .active }
        if let first = alive.first {
            activity = first
            liveRunning = true
        } else {
            activity = nil
            liveRunning = false
            if autoLive && chosen && ActivityAuthorizationInfo().areActivitiesEnabled {
                startLive(silent: true)
                return
            }
        }
        liveAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
    }

    func startLive(silent: Bool = false) {
        liveAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
        guard liveAllowed else {
            if !silent { toast = "系统关了实时活动：设置 → 煤球岛 → 实时活动" }
            return
        }

        for old in Activity<PetAttributes>.activities {
            Task { await old.end(dismissalPolicy: .immediate) }
        }

        let attrs = PetAttributes(startedAt: pet.bornAt)
        let snap = pet.snapshot(reaction: activeReaction)
        do {
            if #available(iOS 16.2, *) {
                let content = ActivityContent(state: snap, staleDate: nil)
                activity = try Activity.request(attributes: attrs, content: content, pushType: nil)
            } else {
                activity = try Activity.request(attributes: attrs, contentState: snap, pushType: nil)
            }
            liveRunning = true
            autoLive = true
            lastPushedKey = fingerprint(snap)
            if !silent { toast = "煤球爬上台子了" }
            Haptics.success()
        } catch {
            liveRunning = false
            if !silent { toast = "没能上台：\(error.localizedDescription)" }
        }
    }

    func stopLive() {
        for item in Activity<PetAttributes>.activities {
            Task { await item.end(dismissalPolicy: .immediate) }
        }
        activity = nil
        liveRunning = false
        autoLive = false
        lastPushedKey = ""
        toast = "煤球回窝里了"
    }

    // MARK: - 其他

    func rename(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        pet.name = String(trimmed.prefix(6))
        save()
        pushIfChanged(force: true)
    }

    func resetAll() {
        stopLive()
        pet = PetState()
        chosen = false
        lastStage = 0
        save()
        UserDefaults.standard.removeObject(forKey: saveKey)
        toast = "回到起点了"
    }
}
