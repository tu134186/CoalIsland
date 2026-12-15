import ActivityKit
import Combine
import Foundation

/// 全局宠物仓：存档 + 实时活动
final class PetStore: ObservableObject {
    static let shared = PetStore()

    @Published var pet: PetState
    @Published var liveRunning = false
    @Published var liveAllowed = true
    @Published var toast: String?
    @Published var feedPulse = 0
    @Published var patPulse = 0
    @Published var now = Date()
    @Published var chosen = false
    @Published var evolutionNotice: String?
    /// 用户希望它一直在岛上（进前台自动恢复）
    var autoLive: Bool {
        get { UserDefaults.standard.bool(forKey: "coal_auto_live") }
        set { UserDefaults.standard.set(newValue, forKey: "coal_auto_live") }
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
            lastStage = pet.stage
            evolutionNotice = "进化了 · \(pet.stageName)"
            Haptics.success()
            save()
            pushIfChanged(force: true)
        }
        if Date().timeIntervalSince(lastSavedAt) > 45 {
            save()
        }
        pushIfChanged()
    }

    // MARK: - 选宠

    func choose(_ species: PetSpecies) {
        var fresh = PetState()
        fresh.speciesRaw = species.rawValue
        fresh.name = species.defaultName
        pet = fresh
        chosen = true
        lastStage = 0
        save()
        pushIfChanged(force: true)
    }

    // MARK: - 互动

    func feed() {
        guard pet.feed() else {
            toast = "它嘴里还塞着呢"
            return
        }
        save()
        feedPulse += 1
        pushIfChanged(force: true)
        Haptics.tap(strong: true)
    }

    func headpat() {
        guard pet.petHead() else { return }
        save()
        patPulse += 1
        pushIfChanged(force: true)
        Haptics.tap(strong: false)
    }

    // MARK: - 快照

    private func fingerprint(_ s: PetAttributes.ContentState) -> String {
        "\(s.hunger)|\(s.mood)|\(s.bond)|\(s.level)|\(s.expressionRaw)|\(s.word)"
    }

    func pushIfChanged(force: Bool = false) {
        guard let act = activity, act.activityState == .active else { return }
        let snap = pet.snapshot()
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
            // 之前开着、被系统收了 → 回来自动重新上岛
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

        // 清掉旧的，保证只有一个
        for old in Activity<PetAttributes>.activities {
            Task { await old.end(dismissalPolicy: .immediate) }
        }

        let attrs = PetAttributes(startedAt: pet.bornAt)
        let snap = pet.snapshot()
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
            toast = "没能上台：\(error.localizedDescription)"
        }
    }

    func stopLive() {
        let list = Activity<PetAttributes>.activities
        for item in list {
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
