# 煤球岛 CoalIsland

在灵动岛上养一只小家伙。

## 它是什么

一只住在 iPhone 灵动岛里的宠物。收起时它是灵动岛两侧的小家伙，长按展开能看到它的名字、等级和状态。锁屏上也能看到。

打开 App 才是主场：它会呼吸、会眨眼、会飘，点它会冒爱心。

## 怎么玩

| 动作 | 效果 |
| --- | --- |
| 喂食 | 饱食度 +26，心情 +5，亲密 +1.6（有 20 秒冷却） |
| 摸摸 | 心情 +4.5，亲密 +0.7（有 3 秒冷却） |
| 不管它 | 每小时饿 9 点；饿了心情会掉 |

状态按真实时间推演，退出 App 也在流逝。

## 四种宠物 · 三个阶段

| 物种 | 一阶 | 二阶 | 三阶 |
| --- | --- | --- | --- |
| 煤球 | 煤渣 | 煤球 | 煤王 |
| 史莱姆 | 水珠 | 果冻 | 晶核 |
| 小幽灵 | 雾团 | 游魂 | 灵主 |
| 像素猫 | 8bit 猫 | 16bit 猫 | 王猫 |

- Lv.1–3 一阶，Lv.4–8 二阶，Lv.9+ 三阶
- 进阶会换外观：煤球长出煤晶、再长出火冠；史莱姆结出冰晶、再点亮金色核心；幽灵长出尾巴、再戴上光环；像素猫多出一颗星、再戴上皇冠
- 进化时顶部会弹出金色横幅

等级算法：`1 + √((喂食次数 + 摸头次数×0.5 + 陪伴天数×2) / 4)`

## 安装

IPA 用 TrollStore 装。装上第一次打开会问你要养哪一只。

打开后把首页的「灵动岛」开关打开，它就会爬到灵动岛上。

## 已知限制

**系统规定实时活动最长挂 8 小时**，到点系统会收走，灵动岛上就没它了。回到 App 点一下开关就能重新上线。这是 iOS 的限制，不是 bug。

## 构建

GitHub Actions（macos-15 + XcodeGen）：

```
xcodegen generate
xcodebuild -project CoalIsland.xcodeproj -scheme CoalIsland \
  -configuration Release -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
```

## 技术要点

- `ActivityKit` 实时活动，`ActivityConfiguration` + `DynamicIsland` 三态（compactLeading / compactTrailing / minimal / expanded）
- 宠物状态全部塞进 `ContentState` 快照传递，App 和 Widget 之间不用 App Group
- 宠物造型全部是 SwiftUI 的 `Shape` / `Path` 手绘，没有一张位图（图标除外）
- 部署目标 iOS 16.1（ActivityKit 的最低要求）

## 版本

- 0.2 — 煤球单体，验证灵动岛可用性
- 1.0 — 四物种 + 三阶段进化 + 选宠流程
