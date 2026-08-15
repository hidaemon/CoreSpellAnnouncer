-- 核心技能团队通告插件 (TBC 2.5.6 终极多账号通用版 - 完美优化坠落/环境致死报幕)

-- 1. 插件全局状态开关（默认开启）
local IsAnnouncerEnabled = true

-- 活跃度模块独立开关（默认开启，状态存档）
local IsActivityEnabled = true

-- 前置声明：UI 窗口在文件末尾创建，但登录回调和斜杠命令需要引用
local uiFrame
local ToggleActivityUI

-- 2. 终极重构配置：确保所有文本均包含 %s 占位符，完美注入技能超链接
-- class 字段用于 UI 技能监控页按职业分组；无 class 的归入「其他」
local TrackedSpells = {
    -- 【牧师】
    [33206] = { text = "已对 [%s] 施放 %s！8秒极限减伤开启！", name = "痛苦压制", class = "牧师" },
    [6346]  = { text = "已对 [%s] 施放 %s！防恐结界已就位！", name = "防护恐惧结界", class = "牧师" },
    -- 【德鲁伊】
    [29166] = { text = "已对 [%s] 施放 %s！注意回蓝！", name = "激活", class = "德鲁伊" },
    -- 【圣骑士】
    [633]   = { text = "已对 [%s] 施放 %s！圣疗救场，注意过量！", name = "圣疗术", class = "圣骑士" },
    [2800]  = { text = "已对 [%s] 施放 %s！圣疗救场，注意过量！", name = "圣疗术", class = "圣骑士" },
    [5211]  = { text = "已对 [%s] 施放 %s！圣疗救场，注意过量！", name = "圣疗术", class = "圣骑士" },
    [10310] = { text = "已对 [%s] 施放 %s！圣疗救场，注意过量！", name = "圣疗术", class = "圣骑士" },
    [27154] = { text = "已对 [%s] 施放 %s！圣疗救场，注意过量！", name = "圣疗术", class = "圣骑士" },
    [1022]  = { text = "已对 [%s] 施放 %s！", name = "保护祝福", class = "圣骑士" },
    [5599]  = { text = "快对 [%s] 施放 %s！", name = "保护祝福", class = "圣骑士" },
    [10278] = { text = "已对 [%s] 施放 %s！", name = "保护祝福", class = "圣骑士" },
    [6940]  = { text = "已对 [%s] 施放 %s！", name = "牺牲祝福", class = "圣骑士" },
    [20729] = { text = "已对 [%s] 施放 %s！", name = "牺牲祝福", class = "圣骑士" },
    -- 【萨满】
    [2825]  = { text = "已施放 %s！全员爆发！", name = "嗜血", class = "萨满" },
    [32182] = { text = "已施放 %s！全员爆发！", name = "英勇", class = "萨满" },
    -- 【法师】
    [45438] = { text = "已开启 %s！10秒无敌，治疗不用管！", name = "寒冰屏障", class = "法师" },
    -- 【战士】
    [12975] = { text = "已开启 %s！生命上限提高，治疗注意抬血！", name = "破釜沉舟", class = "战士" },
    [871]   = { text = "已开启 %s！极限减伤开启，持续10秒！", name = "盾墙", class = "战士" },
    [1160]  = { text = "已开启 %s！极限减伤开启，持续10秒！", name = "盾墙", class = "战士" },
    [11601] = { text = "已开启 %s！极限减伤开启，持续10秒！", name = "盾墙", class = "战士" },
    [3411]  = { text = "[%s] 已对 [%s] 施放 %s！战士已挡刀，注意抬血！", name = "援护", class = "战士" },
    -- 【猎人】
    [34477] = { text = "已对 [%s] 施放 %s！仇恨转移", name = "误导", class = "猎人" },
}

-- 职业分组显示顺序（UI 技能监控页使用）
local SpellClassOrder = { "牧师", "德鲁伊", "圣骑士", "萨满", "法师", "战士", "猎人", "盗贼", "术士" }

-- 非职业技能的功能开关（UI「其他」分组，固定在列表最下面）
local OtherToggles = {
    { key = "POLY",      label = "破羊通报（变形术被打破）" },
    { key = "INTERRUPT", label = "打断通报（打断怪物施法）" },
    { key = "DEATH",     label = "死亡报幕（凶手/伤害通报）" },
}

-- 技能/功能开关状态（默认全部开启；关闭项存入存档 CoreSpellAnnouncerDB.spellDisabled）
local function IsSpellEnabled(key)
    if not CoreSpellAnnouncerDB or not CoreSpellAnnouncerDB.spellDisabled then return true end
    return not CoreSpellAnnouncerDB.spellDisabled[key]
end

local function SetSpellEnabled(key, enabled)
    CoreSpellAnnouncerDB = CoreSpellAnnouncerDB or {}
    CoreSpellAnnouncerDB.spellDisabled = CoreSpellAnnouncerDB.spellDisabled or {}
    CoreSpellAnnouncerDB.spellDisabled[key] = (not enabled) or nil
end

-- 3. 破控检测专属配置
local PolymorphIDs = {
    [118] = true, [12824] = true, [12825] = true, [12826] = true, [28271] = true, [28272] = true,
}

-- 4. 运行时伤害缓存及团队列表缓存
local LastDamageCache = {}
local GroupGUIDs = {}

-- 5. 创建事件监听框架
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN") 
frame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED") 
frame:RegisterEvent("GROUP_ROSTER_UPDATE")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
frame:RegisterEvent("PARTY_LEADER_CHANGED")
frame:RegisterEvent("CHAT_MSG_ADDON")

-- 6. 更新图标外观
local minimapBtn
local UpdateModeText   -- 前置声明：在 UI 段定义，事件回调中引用
local function UpdateMinimapButtonLook()
    if not minimapBtn then return end
    if IsAnnouncerEnabled then
        minimapBtn.icon:SetVertexColor(1, 1, 1)
        minimapBtn.bg:SetVertexColor(0, 1, 0)
    else
        minimapBtn.icon:SetVertexColor(0.4, 0.4, 0.4)
        minimapBtn.bg:SetVertexColor(1, 0, 0)
    end
end

-- 7. 切换插件状态
local function ToggleAnnouncer(silent)
    IsAnnouncerEnabled = not IsAnnouncerEnabled
    UpdateMinimapButtonLook()
    if not silent then
        if IsAnnouncerEnabled then
            print("|cff00ff00[核心技能通告] 插件已【开启】。|r")
        else
            print("|cffff0000[核心技能通告] 插件已【关闭】。|r")
        end
    end
end

-- 8. 广播权限 + 插件间暗语通讯（防聊天污染）
-- 规则：团长/队长装了插件 → 只有团长广播；团长没装 → 第一个打开 UI 窗口的人
-- 认领为唯一广播员，其他人都只能 print 到本地（仅自己可见）。
-- 暗语走 SendAddonMessage，聊天框不可见，发送者由服务器校验无法伪造。
local ADDON_PREFIX = "CSA"
local addonUsers = {}        -- 已知装了本插件的团员名字
local claimedName = nil      -- 已认领的广播员（仅团长没装插件时生效）
local lastPingTime = 0

if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    C_ChatInfo.RegisterAddonMessagePrefix(ADDON_PREFIX)
end

local function SendAddon(msg)
    if not (IsInRaid() or IsInGroup()) then return end
    local channel = IsInRaid() and "RAID" or "PARTY"
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        C_ChatInfo.SendAddonMessage(ADDON_PREFIX, msg, channel)
    elseif SendAddonMessage then
        SendAddonMessage(ADDON_PREFIX, msg, channel)
    end
end

local function IsNameInGroup(name)
    if not name then return false end
    if name == UnitName("player") then return true end
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            if UnitName("raid" .. i) == name then return true end
        end
    elseif IsInGroup() then
        for i = 1, GetNumGroupMembers() - 1 do
            if UnitName("party" .. i) == name then return true end
        end
    end
    return false
end

local function GetGroupLeaderName()
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            local name, rank = GetRaidRosterInfo(i)
            if rank == 2 and name then return Ambiguate(name, "none") end
        end
    elseif IsInGroup() then
        if UnitIsGroupLeader("player") then return UnitName("player") end
        for i = 1, GetNumGroupMembers() - 1 do
            if UnitIsGroupLeader("party" .. i) then return UnitName("party" .. i) end
        end
    end
    return nil
end

local function IsBroadcastLeader()
    if IsInRaid() or IsInGroup() then
        return UnitIsGroupLeader("player") and true or false
    end
    return false
end

-- 当前唯一广播员：团长装了插件=团长；否则=已认领者；都没有=暂无人
local function GetAnnouncerName()
    if not (IsInRaid() or IsInGroup()) then return nil end
    local myName = UnitName("player")
    local leader = GetGroupLeaderName()
    if leader and (leader == myName or addonUsers[leader]) then return leader end
    if claimedName and IsNameInGroup(claimedName) then return claimedName end
    return nil
end

local function AmIAnnouncer()
    return GetAnnouncerName() == UnitName("player")
end

-- 打开 UI 窗口时尝试认领广播员（团长没装插件且无人认领时生效）
local function TryClaimAnnouncer()
    if not (IsInRaid() or IsInGroup()) then return end
    local myName = UnitName("player")
    local leader = GetGroupLeaderName()
    if leader == myName then return end                           -- 我是团长，天然广播员
    if leader and addonUsers[leader] then return end              -- 团长装了插件
    if claimedName and IsNameInGroup(claimedName) then return end -- 已有人认领
    claimedName = myName
    SendAddon("CLAIM")
    UpdateModeText()
    print("|cff00ff00[核心技能通告] 团长未安装本插件，你已成为本队唯一广播员。|r")
end

-- 收到暗语：报到 PING / 应答 PONG / 认领 CLAIM
local function HandleAddonMessage(msg, sender)
    if not sender or sender == UnitName("player") then return end
    if msg == "PING" then
        if not addonUsers[sender] then
            addonUsers[sender] = true
            SendAddon("PONG")   -- 只回应新面孔，避免 pong 风暴
            UpdateModeText()
        end
    elseif msg == "PONG" then
        if not addonUsers[sender] then
            addonUsers[sender] = true
            UpdateModeText()
        end
    elseif msg == "CLAIM" then
        if not IsNameInGroup(sender) then return end
        local myName = UnitName("player")
        local leader = GetGroupLeaderName()
        if leader and (leader == myName or addonUsers[leader]) then
            if leader == myName then SendAddon("PING") end -- 告知对方：团长有插件
            return  -- 团长装了插件，认领无效
        end
        if not claimedName or not IsNameInGroup(claimedName) then
            claimedName = sender  -- 先到先得
            UpdateModeText()
        elseif claimedName == myName and sender ~= myName then
            -- 冲突裁决（对方 /reload 失忆或同时认领）：名字靠前者优先，
            -- 我优先则重申认领让对方让位，任何时序下两端都收敛到同一人
            if sender < myName then
                claimedName = sender
                UpdateModeText()
            else
                SendAddon("CLAIM")
            end
        end
        -- claimedName 是别人且有效：先到先得，忽略后来者
    end
end

-- 队伍变动时：清理离队者、报到（3 秒节流）、广播员重新宣示认领
local function CommsOnRosterChange()
    for name in pairs(addonUsers) do
        if not IsNameInGroup(name) then addonUsers[name] = nil end
    end
    if claimedName and not IsNameInGroup(claimedName) then
        claimedName = nil
    end
    if IsInRaid() or IsInGroup() then
        local now = GetTime()
        if now - lastPingTime > 3 then
            lastPingTime = now
            SendAddon("PING")
        end
        if claimedName == UnitName("player") then
            SendAddon("CLAIM")
        end
    end
end

-- 辅助发送函数：只有唯一广播员发到频道，其他人只 print 本地（仅自己可见）
local function BroadcastMessage(msg)
    if string.len(msg) > 255 then
        msg = string.sub(msg, 1, 252) .. "..."
    end

    if IsInRaid() then
        if AmIAnnouncer() then
            SendChatMessage(msg, "RAID")
        else
            print(string.format("|cffff5555[仅自己可见]|r %s", msg))
        end
    elseif IsInGroup() then
        if AmIAnnouncer() then
            SendChatMessage(msg, "PARTY")
        else
            print(string.format("|cffff5555[仅自己可见]|r %s", msg))
        end
    else
        print(string.format("|cffffaa00[本地模拟通告]|r %s", msg))
    end
end

-- 实时更新并扫描真正的本队/本团核心成员 GUID 白名单
local function UpdateGroupGUIDCache()
    table.wipe(GroupGUIDs)
    local myGUID = UnitGUID("player")
    if myGUID then GroupGUIDs[myGUID] = true end
    
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            local guid = UnitGUID("raid" .. i)
            if guid then GroupGUIDs[guid] = true end
        end
    elseif IsInGroup() then
        for i = 1, GetNumGroupMembers() - 1 do
            local guid = UnitGUID("party" .. i)
            if guid then GroupGUIDs[guid] = true end
        end
    end
end

-- ====================================================================
-- 活跃度实时监控模块（GCD 窗口法，仿 WCL 口径）
-- 【团本整场累计】：从首次进战斗开始统计，中途死亡/重进本/掉线/小退//reload
-- 均不清零；数据写入 SavedVariables 自动持久化，/csa live reset 手动清零开新一轮
-- ====================================================================
local ActivityTrack = nil       -- 直接引用 CoreSpellAnnouncerDB.activity.track（存档表）
local ActivityTotalTime = 0     -- 累计战斗时长（秒，脱战时间不计入）
local inCombat = false
local combatSegStart = 0
local activityTicker = nil

local ACTIVITY_GCD_WINDOW = 1.5   -- 读条附加/瞬发技能的活跃窗口（一个 GCD）
local ACTIVITY_AUTO_WINDOW = 3.0  -- 平砍/远程自动攻击的活跃窗口

-- 统计闸门：仅在团本副本内统计，野外/5人本/主城的战斗一律忽略
local function IsInRaidInstance()
    local inInstance, instanceType = IsInInstance()
    return inInstance and instanceType == "raid"
end

-- 绑定存档表（登录时调用；存档随 /reload、小退、掉线自动写盘）
local function ActivityEnsureStorage()
    CoreSpellAnnouncerDB = CoreSpellAnnouncerDB or {}
    CoreSpellAnnouncerDB.activity = CoreSpellAnnouncerDB.activity or { totalTime = 0, track = {} }
    ActivityTrack = CoreSpellAnnouncerDB.activity.track
    ActivityTotalTime = CoreSpellAnnouncerDB.activity.totalTime or 0
    -- 清理上次会话遗留的运行态字段，避免把旧窗口重复计入
    local now = GetTime()
    for _, rec in pairs(ActivityTrack) do
        rec.lastTick = now
        rec.activeUntil = 0
    end
end

local function ActivityTouch(guid, name, window)
    if not guid or not ActivityTrack then return end
    local now = GetTime()
    local rec = ActivityTrack[guid]
    if not rec then
        rec = { name = name or "?", activeTime = 0, activeUntil = 0, lastTick = now }
        ActivityTrack[guid] = rec
    end
    if name then rec.name = name end
    -- 缓存职业（用于报告按职业染色；仅在团成员时期可获取，获取一次即可）
    if not rec.class and name then
        local _, classFile = UnitClass(name)
        if classFile then rec.class = classFile end
    end
    local newUntil = now + (window or ACTIVITY_GCD_WINDOW)
    if newUntil > (rec.activeUntil or 0) then rec.activeUntil = newUntil end
end

-- 按职业给名字染色（RAID_CLASS_COLORS 暴雪官方职业色表）
local function ClassColoredName(name, class)
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color then
        return "|c" .. color.colorStr .. name .. "|r"
    end
    return name
end

local function ActivityTickAll()
    if not ActivityTrack then return end
    local now = GetTime()
    for _, rec in pairs(ActivityTrack) do
        local credit = math.min(now, rec.activeUntil or 0) - (rec.lastTick or now)
        if credit > 0 then rec.activeTime = (rec.activeTime or 0) + credit end
        rec.lastTick = now
    end
    -- 战斗期间累计总时长并实时写回存档表（reload/掉线后从最近 2 秒内的存档恢复）
    if inCombat then
        ActivityTotalTime = ActivityTotalTime + (now - combatSegStart)
        combatSegStart = now
        if CoreSpellAnnouncerDB and CoreSpellAnnouncerDB.activity then
            CoreSpellAnnouncerDB.activity.totalTime = ActivityTotalTime
        end
    end
end

local function ActivityCombatStart()
    inCombat = true
    combatSegStart = GetTime()
    -- 【关键修复】新战斗段开始时重置所有成员的结算基准，
    -- 否则上一段遗留的 lastTick 会把两段战斗之间的脱战间隙计入活跃时间
    if ActivityTrack then
        for _, rec in pairs(ActivityTrack) do
            rec.lastTick = combatSegStart
            rec.activeUntil = 0
        end
    end
    if activityTicker then activityTicker:Cancel() end
    activityTicker = C_Timer.NewTicker(2, ActivityTickAll)
end

local function ActivityCombatStop()
    if not inCombat then return end
    ActivityTickAll()  -- 收尾结算本段战斗（含时长累计与写存档）
    inCombat = false
    if activityTicker then activityTicker:Cancel() activityTicker = nil end
end

local function ActivityReset()
    if ActivityTrack then table.wipe(ActivityTrack) end
    ActivityTotalTime = 0
    if CoreSpellAnnouncerDB and CoreSpellAnnouncerDB.activity then
        CoreSpellAnnouncerDB.activity.totalTime = 0
    end
    print("|cff00ff00[活跃度] 统计已清零，下次进战斗开始新一轮累计。|r")
end

-- ====================================================================
-- 换副本检测与重置确认弹窗
-- ====================================================================
StaticPopupDialogs["CORESPELLANNOUNCER_RESET_CONFIRM"] = {
    text = "是否重置活跃度统计？",
    button1 = "重置",
    button2 = "取消",
    OnAccept = function() ActivityReset() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

StaticPopupDialogs["CORESPELLANNOUNCER_NEW_INSTANCE"] = {
    text = "检测到进入新团本：|cffffd200%s|r\n旧统计数据来自：|cffaaaaaa%s|r\n\n是否重置活跃度统计，开始新一轮累计？",
    button1 = "重置",
    button2 = "保留旧数据",
    OnAccept = function() ActivityReset() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- 进入不同团本时：有旧数据则弹窗询问，无数据则静默记录新副本
local function ActivityCheckInstanceChange()
    if not IsActivityEnabled then return end
    local inInst, instType = IsInInstance()
    if not inInst or instType ~= "raid" then return end
    local name, _, _, _, _, _, _, mapID = GetInstanceInfo()
    CoreSpellAnnouncerDB = CoreSpellAnnouncerDB or {}
    CoreSpellAnnouncerDB.activity = CoreSpellAnnouncerDB.activity or { totalTime = 0, track = {} }
    local act = CoreSpellAnnouncerDB.activity

    local hasData = (act.totalTime or 0) > 0
    if not hasData then
        act.instanceID = mapID
        act.instanceName = name
        return
    end
    if act.instanceID == mapID then return end

    local oldName = act.instanceName or "未知副本"
    act.instanceID = mapID      -- 无论选什么都更新记录，避免重复弹窗
    act.instanceName = name
    StaticPopup_Show("CORESPELLANNOUNCER_NEW_INSTANCE", name, oldName)
end

-- 模块开关：开启/关闭活跃度统计（状态写入存档，重登保持；累计数据保留）
local function SetActivityEnabled(enabled, silent)
    IsActivityEnabled = enabled
    if CoreSpellAnnouncerDB then
        CoreSpellAnnouncerDB.activityEnabled = enabled
    end
    if enabled then
        ActivityEnsureStorage()
        -- 开启时若正在团本战斗中，立即以当前时刻为起点开始统计
        if not inCombat and UnitAffectingCombat("player") and IsInRaidInstance() then
            ActivityCombatStart()
        end
    else
        -- 关闭时收尾结算并停止计时器（累计数据保留，重新开启后继续累计）
        ActivityCombatStop()
    end
    if not silent then
        if enabled then
            print("|cff00ff00[活跃度] 模块已【开启】，进入战斗后自动统计。|r")
        else
            print("|cffff0000[活跃度] 模块已【关闭】，统计已暂停（数据保留）。|r")
        end
    end
end

-- 构建活跃度榜单数据（命令行报告与 UI 窗口共用）
local function BuildActivityRows()
    if inCombat then ActivityTickAll() end
    local totalTime = ActivityTotalTime or 0
    local rows = {}
    for guid, rec in pairs(ActivityTrack or {}) do
        local active = rec.activeTime or 0
        if active > 0 or (rec.deaths or 0) > 0 then
            table.insert(rows, { name = rec.name, class = rec.class,
                pct = totalTime > 0 and math.min(100, active / totalTime * 100) or 0,
                active = active, deaths = rec.deaths or 0 })
        end
    end
    table.sort(rows, function(a, b) return a.pct > b.pct end)
    return rows, totalTime
end

local function PrintActivityReport(bottomN)
    if not IsActivityEnabled then
        print("|cffffaa00[活跃度]|r 模块当前已关闭，输入 /csa live on 重新开启。")
        return
    end
    local rows, totalTime = BuildActivityRows()
    if not totalTime or totalTime < 5 then
        print("|cffffaa00[活跃度]|r 暂无数据：进入团本（raid副本）战斗后自动开始累计统计。")
        return
    end

    print(string.format("|cff00ffff[活跃度]|r 本次团本累计%s（战斗时长 %d 秒，仅团本内统计，/csa live reset 清零）:",
        inCombat and "·战斗中" or "", totalTime))
    if #rows == 0 then
        print("  暂无成员动作数据。")
        return
    end

    if bottomN and bottomN > 0 and #rows > bottomN then
        -- 只看倒数 N 名：从最后一名开始打印（保留原始名次便于定位）
        print(string.format("  —— 倒数 %d 名（共 %d 人有数据）——", bottomN, #rows))
        for i = #rows, #rows - bottomN + 1, -1 do
            local r = rows[i]
            local color = r.pct >= 90 and "|cff00ff00" or (r.pct >= 70 and "|cffffff00" or "|cffff0000")
            print(string.format("  %2d. %s%5.1f%%|r  %s（活跃 %d 秒 · 死亡 %d 次）", i, color, r.pct, ClassColoredName(r.name, r.class), r.active, r.deaths))
        end
        return
    end

    for i, r in ipairs(rows) do
        local color = r.pct >= 90 and "|cff00ff00" or (r.pct >= 70 and "|cffffff00" or "|cffff0000")
        print(string.format("  %2d. %s%5.1f%%|r  %s（活跃 %d 秒 · 死亡 %d 次）", i, color, r.pct, ClassColoredName(r.name, r.class), r.active, r.deaths))
    end
end

-- 9. 事件回调核心逻辑
frame:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_REGEN_DISABLED" then
        if IsActivityEnabled and IsInRaidInstance() then ActivityCombatStart() end

    elseif event == "PLAYER_REGEN_ENABLED" then
        if IsActivityEnabled then ActivityCombatStop() end

    elseif event == "ZONE_CHANGED_NEW_AREA" then
        ActivityCheckInstanceChange()

    elseif event == "PLAYER_LOGIN" or event == "GROUP_ROSTER_UPDATE" or event == "PARTY_LEADER_CHANGED" then
        UpdateGroupGUIDCache()
        CommsOnRosterChange()   -- 插件暗语：报到/清理离队者/广播员重新宣示
        UpdateModeText()   -- 队伍/队长变化时刷新标题栏的团长模式标识
        if event == "PLAYER_LOGIN" then
            -- 恢复上次保存的按钮位置及模块开关状态
            CoreSpellAnnouncerDB = CoreSpellAnnouncerDB or {}
            if CoreSpellAnnouncerDB.activityEnabled == false then
                IsActivityEnabled = false
            end
            if CoreSpellAnnouncerDB.point then
                minimapBtn:ClearAllPoints()
                minimapBtn:SetPoint(
                    CoreSpellAnnouncerDB.point,
                    UIParent,
                    CoreSpellAnnouncerDB.relativePoint or CoreSpellAnnouncerDB.point,
                    CoreSpellAnnouncerDB.x or 0,
                    CoreSpellAnnouncerDB.y or 100
                )
            end
            -- 恢复活跃度窗口位置
            if CoreSpellAnnouncerDB.uiPoint then
                uiFrame:ClearAllPoints()
                uiFrame:SetPoint(
                    CoreSpellAnnouncerDB.uiPoint,
                    UIParent,
                    CoreSpellAnnouncerDB.uiRelativePoint or CoreSpellAnnouncerDB.uiPoint,
                    CoreSpellAnnouncerDB.uiX or 200,
                    CoreSpellAnnouncerDB.uiY or 0
                )
            end
            UpdateMinimapButtonLook()
            -- 绑定活跃度存档并恢复累计数据；若 /reload 发生在团本战斗中，立即接续统计
            if IsActivityEnabled then
                ActivityEnsureStorage()
                if UnitAffectingCombat("player") and IsInRaidInstance() then
                    ActivityCombatStart()
                end
            end
            print("|cff00ff00CoreSpellAnnouncer 加载成功！|r")
        end

    elseif event == "CHAT_MSG_ADDON" then
        -- 插件暗语：prefix, text, channel, sender = ...
        local prefix, msg, _, sender = ...
        if prefix == ADDON_PREFIX then
            HandleAddonMessage(msg, sender and Ambiguate(sender, "none") or nil)
        end

    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        local timestamp, subEvent, hideCaster, sourceGUID, sourceName, sourceFlags, sourceRaidFlags, destGUID, destName, destFlags, destRaidFlags, param12, param13, param14, param15, param16, param17 = CombatLogGetCurrentEventInfo()

        -- 活跃度后台跟踪：独立开关 + 团本闸门 + 战斗中才记录（热路径只做查表+时间戳比较）
        if IsActivityEnabled and inCombat and sourceGUID and GroupGUIDs[sourceGUID] then
            if subEvent == "SPELL_CAST_START" then
                local castMs = select(4, GetSpellInfo(param12)) or 0
                ActivityTouch(sourceGUID, sourceName, castMs / 1000 + ACTIVITY_GCD_WINDOW)
            elseif subEvent == "SPELL_CAST_SUCCESS" or subEvent == "SPELL_CHANNEL_START" then
                ActivityTouch(sourceGUID, sourceName, ACTIVITY_GCD_WINDOW)
            elseif subEvent == "SWING_DAMAGE" or subEvent == "SWING_MISSED"
                or subEvent == "RANGE_DAMAGE" or subEvent == "RANGE_MISSED" then
                ActivityTouch(sourceGUID, sourceName, ACTIVITY_AUTO_WINDOW)
            end
        end

        -- 活跃度统计：团员死亡计数（延迟 0.1 秒排除猎人假死，随存档持久化）
        if IsActivityEnabled and inCombat and subEvent == "UNIT_DIED"
            and destGUID and GroupGUIDs[destGUID] then
            local dGUID, dName = destGUID, destName
            C_Timer.After(0.1, function()
                if dName and UnitExists(dName) and UnitIsFeignDeath(dName) then return end
                if not ActivityTrack then return end
                local rec = ActivityTrack[dGUID]
                if rec then
                    rec.deaths = (rec.deaths or 0) + 1
                else
                    ActivityTrack[dGUID] = { name = dName or "?", activeTime = 0, activeUntil = 0, lastTick = GetTime(), deaths = 1 }
                end
            end)
        end

        if not IsAnnouncerEnabled then return end

        -- ====================================================================
        -- 核心逻辑A：拦截常规核心技能释放成功
        -- ====================================================================
        if subEvent == "SPELL_CAST_SUCCESS" then
            local spellID = param12
            local spellData = TrackedSpells[spellID]
            if spellData and IsSpellEnabled(spellID) then
                if sourceGUID and GroupGUIDs[sourceGUID] then
                    local targetName = destName or "大家"
                    local currentSpellLink = GetSpellLink(spellID) or string.format("\124cff71d51a\124Hspell:%d:0\124h[%s]\124h\124r", spellID, spellData.name)
                    
                    local mainMsg
                    local _, count = string.gsub(spellData.text, "%%s", "")
                    
                    if count == 3 then
                        -- 三参数格式：施法者、目标、技能链接（确保"谁对谁"信息完整）
                        mainMsg = string.format(spellData.text, sourceName or "未知", targetName, currentSpellLink)
                    elseif count == 2 then
                        mainMsg = string.format(spellData.text, targetName, currentSpellLink)
                    else
                        mainMsg = string.format(spellData.text, currentSpellLink)
                    end
                    
                    if count < 3 and sourceGUID ~= UnitGUID("player") and sourceName then
                        mainMsg = "[" .. sourceName .. "] " .. mainMsg
                    end
                    
                    BroadcastMessage(mainMsg)
                end
            end
            
        -- ====================================================================
        -- 核心逻辑B：拦截控制被伤害打破
        -- ====================================================================
        elseif subEvent == "SPELL_AURA_BROKEN_SPELL" or subEvent == "SPELL_AURA_BROKEN" then
            local polySpellID = param12
            if PolymorphIDs[polySpellID] and IsSpellEnabled("POLY") then
                if sourceGUID and GroupGUIDs[sourceGUID] then
                    local polyLink = GetSpellLink(polySpellID) or string.format("\124cff71d51a\124Hspell:%d:0\124h[变形术]\124h\124r", polySpellID)
                    local attackerName = sourceName or "友方AOE/DOT"
                    
                    local breakerSpellName = "普通攻击"
                    if subEvent == "SPELL_AURA_BROKEN_SPELL" then
                        local breakerSpellID = param15
                        local breakerSpellString = param16 or "未知技能"
                        if breakerSpellID then
                            local breakerLink = GetSpellLink(breakerSpellID)
                            breakerSpellName = breakerLink or string.format("\124cff71d51a\124Hspell:%d:0\124h[%s]\124h\124r", breakerSpellID, breakerSpellString)
                        else
                            breakerSpellName = "[" .. breakerSpellString .. "]"
                        end
                    end
                    
                    local starIcon = "\124TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0\124t"
                    local targetMonster = destName or "怪物"
                    local brokenMsg = string.format("%s ［%s］的 %s 打破了 ［%s］的 %s！", starIcon, attackerName, breakerSpellName, targetMonster, polyLink)
                    
                    BroadcastMessage(brokenMsg)
                end
            end

        -- ====================================================================
        -- 核心逻辑D：打断怪物施法通告（事件驱动，自动覆盖所有打断技能）
        -- ====================================================================
        elseif subEvent == "SPELL_INTERRUPT" then
            -- 参数说明（TBC 2.5.6 实测）：param12/13 = 玩家使用的打断技能，param15/16 = 被打断的怪物法术
            -- 只通报本队/本团成员打断、且目标是怪物/NPC（过滤PVP打断玩家）
            if IsSpellEnabled("INTERRUPT") and sourceGUID and GroupGUIDs[sourceGUID] and destGUID and string.sub(destGUID, 1, 7) ~= "Player-" then
                local interrupterName = sourceName or "队友"
                local monsterName = destName or "怪物"

                local kickSpellID = param12
                local kickSpellName = param13 or "打断技能"
                local kickLink
                if kickSpellID then
                    kickLink = GetSpellLink(kickSpellID) or string.format("\124cff71d51a\124Hspell:%d:0\124h[%s]\124h\124r", kickSpellID, kickSpellName)
                else
                    kickLink = "[" .. kickSpellName .. "]"
                end

                local interruptedSpellID = param15
                local interruptedSpellName = param16 or "未知法术"
                local interruptedLink
                if interruptedSpellID then
                    interruptedLink = GetSpellLink(interruptedSpellID) or string.format("\124cff71d51a\124Hspell:%d:0\124h[%s]\124h\124r", interruptedSpellID, interruptedSpellName)
                else
                    interruptedLink = "[" .. interruptedSpellName .. "]"
                end

                local kickIcon = "\124TInterface\\TargetingFrame\\UI-RaidTargetingIcon_6:0\124t"
                local kickMsg = string.format("%s [%s] 用 %s 打断了 [%s] 的 %s！", kickIcon, interrupterName, kickLink, monsterName, interruptedLink)

                BroadcastMessage(kickMsg)
            end

        -- ====================================================================
        -- 核心逻辑C：伤害数据后台实时记录 & 权威死亡事件触发报幕
        -- ====================================================================
        else
            local isDestPlayer = destGUID and (string.sub(destGUID, 1, 7) == "Player-")
            
            if isDestPlayer and destGUID and GroupGUIDs[destGUID] and destName then
                if string.find(subEvent, "_DAMAGE") then
                    local amount, overkill, spellLinkName
                    local killerName = sourceName or "未知敌方"
                    local isEnvDamage = false  -- 是否是自然/环境伤害标记

                    if subEvent == "SPELL_DAMAGE" or subEvent == "SPELL_PERIODIC_DAMAGE" or subEvent == "SPELL_BUILDING_DAMAGE" then
                        amount = param15
                        overkill = param16
                        
                        local dmgSpellID = param12
                        local dmgSpellName = param13 or "未知技能"
                        spellLinkName = GetSpellLink(dmgSpellID) or string.format("\124cff71d51a\124Hspell:%d:0\124h[%s]\124h\124r", dmgSpellID, dmgSpellName)
                    elseif subEvent == "SWING_DAMAGE" then
                        amount = param12
                        overkill = param13
                        spellLinkName = "普通攻击"
                    elseif subEvent == "ENVIRONMENTAL_DAMAGE" then
                        -- 【核心优化】：针对坠落及自然环境伤害进行深度优化和中文汉化
                        amount = param13
                        overkill = param14
                        isEnvDamage = true
                        killerName = "环境伤害"
                        
                        local envType = tostring(param12 or ""):upper()
                        if envType == "FALLING" then 
                            spellLinkName = "\124cffff5500[高处坠落]\124r"
                        elseif envType == "DROWNING" then 
                            spellLinkName = "\124cff00aaff[溺水窒息]\124r"
                        elseif envType == "FATIGUE" then 
                            spellLinkName = "\124cff888888[深海疲劳]\124r"
                        elseif envType == "LAVA" then 
                            spellLinkName = "\124cffff0000[岩浆烧灼]\124r"
                        elseif envType == "FIRE" then 
                            spellLinkName = "\124cffffaa00[火焰灼烧]\124r"
                        elseif envType == "SLIME" then 
                            spellLinkName = "\124cff00ff00[强酸毒液]\124r"
                        else 
                            spellLinkName = "\124cffffaa00[" .. envType .. "]\124r" 
                        end
                    end

                    if amount and amount > 0 then
                        LastDamageCache[destName] = {
                            killer = killerName,
                            spell = spellLinkName,
                            amount = amount,
                            overkill = overkill or 0,
                            isEnv = isEnvDamage,
                            time = GetTime()
                        }
                    end
                
                -- 当白名单里的真正的玩家团员宣告死亡时
                elseif subEvent == "UNIT_DIED" and IsSpellEnabled("DEATH") then
                    C_Timer.After(0.1, function()
                        if UnitExists(destName) then
                            if UnitIsFeignDeath(destName) then
                                return 
                            end
                        end

                        local cache = LastDamageCache[destName]
                        if cache and (GetTime() - cache.time < 5) then
                            local deathIcon = "\124TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:0\124t"
                            local deathMsg
                            
                            -- 根据伤害类型，输出更加人性化、流畅的无语病文本
                            if cache.isEnv then
                                deathMsg = string.format("%s ［%s］不幸死于 %s！(伤害:%d, 过量:%d)", 
                                    deathIcon, destName, cache.spell, cache.amount, cache.overkill)
                            else
                                deathMsg = string.format("%s ［%s］被 ［%s］的 %s 击杀了！(伤害:%d, 过量:%d)", 
                                    deathIcon, destName, cache.killer, cache.spell, cache.amount, cache.overkill)
                            end
                            
                            BroadcastMessage(deathMsg)
                            LastDamageCache[destName] = nil
                        end
                    end)
                end
            end
        end
    end
end)

-- 10. 命令行控制
SLASH_CORESPELLANNOUNCER1 = "/csa"
SLASH_CORESPELLANNOUNCER2 = "/通告"
SlashCmdList["CORESPELLANNOUNCER"] = function(msg)
    msg = string.lower(strtrim(msg or ""))
    local liveNum = string.match(msg, "^live%s+(%d+)$")
    if msg == "live" then
        PrintActivityReport()
    elseif liveNum then
        PrintActivityReport(tonumber(liveNum))
    elseif msg == "live on" then
        SetActivityEnabled(true, false)
    elseif msg == "live off" then
        SetActivityEnabled(false, false)
    elseif msg == "live reset" then
        ActivityReset()
    elseif msg == "ui" then
        ToggleActivityUI()
    elseif msg == "help" then
        print("|cff00ffff[核心技能通告] 可用命令：|r")
        print("  /csa —— 开启/关闭聊天频道通告")
        print("  /csa ui —— 打开/关闭活跃度监视窗口")
        print("  /csa live —— 查看全团活跃度统计（仅自己可见）")
        print("  /csa live N —— 只看活跃度倒数 N 名，如 /csa live 5")
        print("  /csa live on —— 开启活跃度统计模块（重登保持）")
        print("  /csa live off —— 关闭活跃度统计模块（重登保持）")
        print("  /csa live reset —— 清零累计数据，开始新一轮统计")
    else
        ToggleAnnouncer(false)
    end
end

-- ====================================================================
-- 11. 创建小地图安全控制按钮
-- ====================================================================
minimapBtn = CreateFrame("Button", "CoreSpellAnnouncerMinimapButton", UIParent)
minimapBtn:SetSize(34, 34)
minimapBtn:SetFrameStrata("DIALOG")
minimapBtn:SetFrameLevel(100)
minimapBtn:SetPoint("CENTER", UIParent, "CENTER", 0, 100)

minimapBtn:RegisterForDrag("RightButton")
minimapBtn:SetMovable(true)
minimapBtn:SetClampedToScreen(true)
minimapBtn.isDragging = false
-- 仅 Shift+右键 才允许拖拽移动，普通右键留给点击开关 UI
minimapBtn:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() then
        self.isDragging = true
        self:StartMoving()
    end
end)
minimapBtn:SetScript("OnDragStop", function(self)
    if not self.isDragging then return end
    self.isDragging = false
    self:StopMovingOrSizing()
    -- 拖拽结束自动保存位置
    CoreSpellAnnouncerDB = CoreSpellAnnouncerDB or {}
    local point, _, relativePoint, x, y = self:GetPoint(1)
    CoreSpellAnnouncerDB.point = point
    CoreSpellAnnouncerDB.relativePoint = relativePoint
    CoreSpellAnnouncerDB.x = x
    CoreSpellAnnouncerDB.y = y
end)

minimapBtn.bg = minimapBtn:CreateTexture(nil, "BACKGROUND")
minimapBtn.bg:SetSize(34, 34)
minimapBtn.bg:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
minimapBtn.bg:SetPoint("CENTER", 0, 0)
minimapBtn.bg:SetVertexColor(0, 1, 0)

minimapBtn.icon = minimapBtn:CreateTexture(nil, "ARTWORK")
minimapBtn.icon:SetSize(20, 20)
minimapBtn.icon:SetTexture("Interface\\Icons\\Spell_Holy_Purify")
minimapBtn.icon:SetPoint("CENTER", -1, 1)

minimapBtn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

minimapBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
minimapBtn:SetScript("OnClick", function(self, button)
    if button == "LeftButton" then
        ToggleAnnouncer(false)
    elseif button == "RightButton" and not IsShiftKeyDown() then
        ToggleActivityUI()
    end
end)

minimapBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("核心技能团队通告", 1, 1, 1)
    if IsAnnouncerEnabled then
        GameTooltip:AddLine("通告功能: |cff00ff00已开启|r")
    else
        GameTooltip:AddLine("通告功能: |cffff0000已关闭|r")
    end
    if IsActivityEnabled then
        GameTooltip:AddLine("活跃度模块: |cff00ff00已开启|r")
    else
        GameTooltip:AddLine("活跃度模块: |cffff0000已关闭|r")
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cff00ffff左键点击|r: 开启/关闭通告功能", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("|cff00ffff右键点击|r: 打开/关闭监视窗口", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("|cff00ffffShift+右键拖拽|r: 移动图标位置", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("|cff00ffff/csa live|r: 查看全团活跃度（仅自己可见）", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("|cff00ffff/csa live on/off|r: 开启/关闭活跃度模块", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("|cff00ffff/csa ui|r: 打开/关闭活跃度监视窗口", 0.8, 0.8, 0.8)
    GameTooltip:Show()
end)

minimapBtn:SetScript("OnLeave", function(self) GameTooltip:Hide() end)
-- ====================================================================
-- 12. 活跃度监视窗口（/csa ui 开关，ESC 关闭，可拖拽，位置记忆）
-- ====================================================================
uiFrame = CreateFrame("Frame", "CoreSpellAnnouncerUI", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
uiFrame:SetSize(360, 560)
uiFrame:SetPoint("CENTER", UIParent, "CENTER", 200, 0)
uiFrame:SetFrameStrata("DIALOG")
uiFrame:SetMovable(true)
uiFrame:EnableMouse(true)
uiFrame:RegisterForDrag("LeftButton")
uiFrame:SetClampedToScreen(true)
uiFrame:SetBackdrop({
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
})
uiFrame:SetBackdropColor(0.02, 0.02, 0.02, 0.78)
uiFrame:SetBackdropBorderColor(1, 0.82, 0, 0.9)
uiFrame:Hide()
tinsert(UISpecialFrames, "CoreSpellAnnouncerUI")  -- 支持 ESC 关闭

uiFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
uiFrame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    CoreSpellAnnouncerDB = CoreSpellAnnouncerDB or {}
    local point, _, relativePoint, x, y = self:GetPoint(1)
    CoreSpellAnnouncerDB.uiPoint = point
    CoreSpellAnnouncerDB.uiRelativePoint = relativePoint
    CoreSpellAnnouncerDB.uiX = x
    CoreSpellAnnouncerDB.uiY = y
end)

-- 标题（左上角）
uiFrame.title = uiFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
uiFrame.title:SetPoint("TOPLEFT", 10, -8)
uiFrame.title:SetText("|cffffd200核心技能通告|r")

-- 广播模式标识（标题右侧）：团长=绿色「团长模式」，认领广播员=绿色「广播员模式」，
-- 其余=红色「非团长模式」
uiFrame.modeText = uiFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
uiFrame.modeText:SetPoint("LEFT", uiFrame.title, "RIGHT", 10, 0)

-- 底部广播员行（两个 Tab 常驻显示）：当前谁拥有频道广播权，名字按职业染色
uiFrame.announcerText = uiFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
uiFrame.announcerText:SetPoint("BOTTOMLEFT", 10, 8)
uiFrame.announcerText:SetJustifyH("LEFT")

-- 按名字查团员的职业（用于广播员名字染色）
local function GetGroupMemberClass(name)
    if not name then return nil end
    if name == UnitName("player") then
        local _, class = UnitClass("player")
        return class
    end
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            if UnitName("raid" .. i) == name then
                local _, class = UnitClass("raid" .. i)
                return class
            end
        end
    elseif IsInGroup() then
        for i = 1, GetNumGroupMembers() - 1 do
            if UnitName("party" .. i) == name then
                local _, class = UnitClass("party" .. i)
                return class
            end
        end
    end
    return nil
end

UpdateModeText = function()
    if not uiFrame or not uiFrame.modeText then return end
    if IsBroadcastLeader() then
        uiFrame.modeText:SetText("|cff00ff00【团长模式】|r")
    elseif AmIAnnouncer() then
        uiFrame.modeText:SetText("|cff00ff00【广播员模式】|r")
    else
        uiFrame.modeText:SetText("|cffff0000【非团长模式】|r")
    end
    if uiFrame.announcerText then
        local myName = UnitName("player")
        local announcer = GetAnnouncerName()
        if not (IsInRaid() or IsInGroup()) then
            uiFrame.announcerText:SetText("|cff888888当前广播员：无（未组队）|r")
        elseif announcer == myName then
            uiFrame.announcerText:SetText("|cff00ff00当前广播员：你（消息发到频道）|r")
        elseif announcer then
            uiFrame.announcerText:SetText("当前广播员：" ..
                ClassColoredName(announcer, GetGroupMemberClass(announcer)))
        else
            uiFrame.announcerText:SetText("|cffff0000当前广播员：暂无（团长未装插件，打开本窗口即可认领）|r")
        end
    end
end
UpdateModeText()

-- 关闭按钮（右上角 X）
uiFrame.closeBtn = CreateFrame("Button", nil, uiFrame, "UIPanelCloseButton")
uiFrame.closeBtn:SetSize(24, 24)
uiFrame.closeBtn:SetPoint("TOPRIGHT", -2, -2)
uiFrame.closeBtn:SetScript("OnClick", function() uiFrame:Hide() end)

-- 帮助按钮（右上角 ?）
uiFrame.helpBtn = CreateFrame("Button", nil, uiFrame)
uiFrame.helpBtn:SetSize(18, 18)
uiFrame.helpBtn:SetPoint("TOPRIGHT", uiFrame.closeBtn, "TOPLEFT", -4, -3)
uiFrame.helpBtn.text = uiFrame.helpBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
uiFrame.helpBtn.text:SetAllPoints()
uiFrame.helpBtn.text:SetText("|cffffd200?|r")
uiFrame.helpBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("活跃度监视 帮助", 1, 1, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cff00ffff/csa live|r  命令行查看榜单", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("|cff00ffff/csa live N|r  只看倒数 N 名", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("|cff00ffff/csa live on/off|r  开关统计模块", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("|cff00ffff/csa live reset|r  清零重新累计", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("|cff00ffff/csa ui|r  开关本窗口", 0.8, 0.8, 0.8)
    GameTooltip:Show()
end)
uiFrame.helpBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- ====================================================================
-- Tab 标签栏（标题栏下方，鼠标点击切换）
-- ====================================================================
local currentTab = 1
local TAB_NAMES = { "活跃度", "技能监控" }
local SPELL_ROW_COUNT = 34

-- 前置声明（Tab 回调与 OnShow 需要引用，定义在下方）
local SelectActivityTab
local RefreshActivityUI

-- 状态行（Tab 栏下方，独占一行，位于重置按钮下方）
uiFrame.status = uiFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
uiFrame.status:SetPoint("TOPLEFT", 10, -80)

-- 按钮下陷效果：按下时文字向右下偏移 1px 且底色变深，松开恢复
local function AddPressEffect(btn)
    btn:SetScript("OnMouseDown", function(self)
        self:SetBackdropColor(0.18, 0.04, 0.03, 0.95)
        self.text:ClearAllPoints()
        self.text:SetPoint("CENTER", 1, -1)
    end)
    btn:SetScript("OnMouseUp", function(self)
        self:SetBackdropColor(0.3, 0.08, 0.05, 0.9)
        self.text:ClearAllPoints()
        self.text:SetAllPoints()
    end)
end

-- 重置按钮（活跃度 Tab 左上方，加大尺寸，带确认弹窗）
uiFrame.resetBtn = CreateFrame("Button", nil, uiFrame, BackdropTemplateMixin and "BackdropTemplate" or nil)
uiFrame.resetBtn:SetSize(80, 24)
uiFrame.resetBtn:SetPoint("TOPLEFT", 10, -50)
uiFrame.resetBtn:SetBackdrop({
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 10,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
})
uiFrame.resetBtn:SetBackdropColor(0.3, 0.08, 0.05, 0.9)
uiFrame.resetBtn:SetBackdropBorderColor(1, 0.4, 0.3, 0.9)
uiFrame.resetBtn.text = uiFrame.resetBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
uiFrame.resetBtn.text:SetAllPoints()
uiFrame.resetBtn.text:SetText("|cffffcccc重置|r")
uiFrame.resetBtn:SetScript("OnClick", function()
    StaticPopup_Show("CORESPELLANNOUNCER_RESET_CONFIRM")
end)
AddPressEffect(uiFrame.resetBtn)

-- 一键设置全部技能/功能开关（含 OtherToggles）
local function SetAllSpellsEnabled(enabled)
    for spellID in pairs(TrackedSpells) do SetSpellEnabled(spellID, enabled) end
    for _, t in ipairs(OtherToggles) do SetSpellEnabled(t.key, enabled) end
end

-- 技能监控 Tab 的批量按钮工厂：样式、颜色、尺寸与「重置」按钮完全一致
local function MakeBulkButton(text, x, onClick)
    local btn = CreateFrame("Button", nil, uiFrame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btn:SetSize(80, 24)
    btn:SetPoint("TOPLEFT", x, -50)
    btn:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    btn:SetBackdropColor(0.3, 0.08, 0.05, 0.9)
    btn:SetBackdropBorderColor(1, 0.4, 0.3, 0.9)
    btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    btn.text:SetAllPoints()
    btn.text:SetText(text)
    btn:SetScript("OnClick", onClick)
    AddPressEffect(btn)
    btn:Hide()
    return btn
end

-- 「全选」「取消选中」按钮（仅技能监控 Tab 显示）
uiFrame.selectAllBtn = MakeBulkButton("|cffffcccc全选|r", 10, function()
    SetAllSpellsEnabled(true)
    RefreshActivityUI()
end)
uiFrame.deselectAllBtn = MakeBulkButton("|cffffcccc取消选中|r", 98, function()
    SetAllSpellsEnabled(false)
    RefreshActivityUI()
end)

-- Tab1 榜单行（最多 25 行）
uiFrame.rows = {}
for i = 1, 25 do
    local fs = uiFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", 12, -102 - (i - 1) * 14)
    fs:SetJustifyH("LEFT")
    fs:SetText("")
    uiFrame.rows[i] = fs
end

-- 技能列表裁剪容器：超出可视区的行不再渲染（防止滚动时与状态栏/按钮重叠）
uiFrame.spellViewport = CreateFrame("Frame", nil, uiFrame)
uiFrame.spellViewport:SetPoint("TOPLEFT", 0, -102)
uiFrame.spellViewport:SetSize(360, 430)
uiFrame.spellViewport:SetClipsChildren(true)

-- Tab2 技能监控行（复选框 + 文本 + 分割线），父级为裁剪容器，y 坐标容器内相对
uiFrame.spellRows = {}
for i = 1, SPELL_ROW_COUNT do
    local row = CreateFrame("Frame", nil, uiFrame.spellViewport)
    row:SetSize(330, 13)
    row:SetPoint("TOPLEFT", 12, -(i - 1) * 13)

    row.cb = CreateFrame("CheckButton", nil, row)
    row.cb:SetSize(16, 16)
    row.cb:SetPoint("LEFT", 0, 0)
    row.cb:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
    row.cb:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
    row.cb:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
    row.cb:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")

    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.text:SetPoint("LEFT", row.cb, "RIGHT", 4, 0)
    row.text:SetJustifyH("LEFT")

    row.line = row:CreateTexture(nil, "ARTWORK")
    row.line:SetSize(330, 1)
    row.line:SetPoint("BOTTOMLEFT", 0, -2)
    row.line:SetColorTexture(1, 0.82, 0, 0.35)
    row.line:Hide()

    row:Hide()
    uiFrame.spellRows[i] = row
end

-- ====================================================================
-- 技能监控页滚动支持（滚动条 + 鼠标滚轮，内容不超高时自动隐藏）
-- ====================================================================
local SCROLL_TOP = -102         -- 内容区顶部（状态行下方，留足间距避免与状态文字擦边）
local SCROLL_VIEWPORT_H = 430   -- 可视区高度（窗口 560 - 顶部 102 - 底部广播员行约 28）
local scrollOffset = 0

uiFrame.scrollSlider = CreateFrame("Slider", "CoreSpellAnnouncerUIScrollBar", uiFrame, "UIPanelScrollBarTemplate")
uiFrame.scrollSlider:SetPoint("TOPRIGHT", -6, SCROLL_TOP - 18)
uiFrame.scrollSlider:SetPoint("BOTTOMRIGHT", -6, 28)
uiFrame.scrollSlider:SetMinMaxValues(0, 0)
uiFrame.scrollSlider:SetValueStep(18)
uiFrame.scrollSlider.scrollStep = 18
uiFrame.scrollSlider:Hide()

-- 滚轮滚动（仅技能监控 Tab 且内容超高时生效）
uiFrame:EnableMouseWheel(true)
uiFrame:SetScript("OnMouseWheel", function(self, delta)
    if currentTab == 2 and uiFrame.scrollSlider:IsShown() then
        uiFrame.scrollSlider:SetValue(scrollOffset - delta * 36)
    end
end)

local sliderUpdating = false
uiFrame.scrollSlider:SetScript("OnValueChanged", function(self, value)
    if sliderUpdating then return end
    scrollOffset = value
    RefreshActivityUI()
end)

-- 构建技能监控列表（按职业分组，同名技能合并为一项、勾选控制所有等级；
-- 无职业的和功能开关归入「其他」垫底；每个标题/条目都携带 keys 列表供勾选控制）
local function BuildSpellListItems()
    local items = {}

    -- 按名字聚合：{ [名字] = {spellID...} }，返回按最低法术ID排序的名字列表
    local function GroupByName(filterFn)
        local byName, order = {}, {}
        for spellID, data in pairs(TrackedSpells) do
            if filterFn(data) then
                if not byName[data.name] then
                    byName[data.name] = { ids = {}, minId = spellID }
                    table.insert(order, data.name)
                end
                table.insert(byName[data.name].ids, spellID)
                if spellID < byName[data.name].minId then byName[data.name].minId = spellID end
            end
        end
        table.sort(order, function(a, b) return byName[a].minId < byName[b].minId end)
        return byName, order
    end

    for _, className in ipairs(SpellClassOrder) do
        local byName, order = GroupByName(function(d) return d.class == className end)
        if #order > 0 then
            local groupKeys = {}
            for _, name in ipairs(order) do
                for _, id in ipairs(byName[name].ids) do table.insert(groupKeys, id) end
            end
            table.insert(items, { header = className, keys = groupKeys })
            for _, name in ipairs(order) do
                local ids = byName[name].ids
                table.sort(ids)
                local label = #ids > 1
                    and string.format("%s |cff888888(全%d级)|r", name, #ids)
                    or  string.format("%s |cff888888(%d)|r", name, ids[1])
                table.insert(items, { keys = ids, label = label })
            end
        end
    end

    -- 「其他」：无职业技能 + 功能开关
    local byName, order = GroupByName(function(d) return not d.class end)
    local otherKeys = {}
    for _, name in ipairs(order) do
        for _, id in ipairs(byName[name].ids) do table.insert(otherKeys, id) end
    end
    for _, t in ipairs(OtherToggles) do table.insert(otherKeys, t.key) end
    table.insert(items, { header = "其他", keys = otherKeys })
    for _, name in ipairs(order) do
        local ids = byName[name].ids
        table.sort(ids)
        local label = #ids > 1
            and string.format("%s |cff888888(全%d级)|r", name, #ids)
            or  string.format("%s |cff888888(%d)|r", name, ids[1])
        table.insert(items, { keys = ids, label = label })
    end
    for _, t in ipairs(OtherToggles) do
        table.insert(items, { keys = { t.key }, label = t.label })
    end
    return items
end

-- Tab 按钮
uiFrame.tabs = {}
for i, name in ipairs(TAB_NAMES) do
    local tab = CreateFrame("Button", nil, uiFrame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    tab:SetSize(88, 20)
    tab:SetPoint("TOPLEFT", 10 + (i - 1) * 94, -26)
    tab:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    tab.text = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tab.text:SetAllPoints()
    tab.text:SetText(name)
    tab.id = i
    tab:SetScript("OnClick", function(self) SelectActivityTab(self.id) end)
    uiFrame.tabs[i] = tab
end

-- Tab 切换：高亮选中标签、切换内容显隐
SelectActivityTab = function(id)
    currentTab = id
    for i, tab in ipairs(uiFrame.tabs) do
        if i == id then
            tab:SetBackdropColor(0.25, 0.2, 0.05, 0.9)
            tab:SetBackdropBorderColor(1, 0.82, 0, 0.9)
            tab.text:SetText("|cffffd200" .. TAB_NAMES[i] .. "|r")
        else
            tab:SetBackdropColor(0.05, 0.05, 0.05, 0.7)
            tab:SetBackdropBorderColor(0.4, 0.4, 0.4, 0.6)
            tab.text:SetText("|cffaaaaaa" .. TAB_NAMES[i] .. "|r")
        end
    end
    local showActivity = (id == 1)
    for i = 1, 25 do uiFrame.rows[i]:SetShown(showActivity) end
    for i = 1, SPELL_ROW_COUNT do uiFrame.spellRows[i]:SetShown(not showActivity) end
    uiFrame.resetBtn:SetShown(showActivity)
    uiFrame.selectAllBtn:SetShown(not showActivity)
    uiFrame.deselectAllBtn:SetShown(not showActivity)
    if showActivity then uiFrame.scrollSlider:Hide() end
    RefreshActivityUI()
end

local uiTicker = nil
RefreshActivityUI = function()
    if not uiFrame:IsShown() then return end
    UpdateModeText()   -- 每次刷新窗口时同步标题栏的团长/非团长模式标识

    -- ============ Tab2：技能监控 ============
    if currentTab == 2 then
        uiFrame.status:SetText("勾选=通报 · 职业框=批量 · 自动保存")
        local items = BuildSpellListItems()

        -- 第一遍：计算每项的纵向偏移与内容总高
        local offsets = {}
        local contentH = 0
        for idx, item in ipairs(items) do
            if item.header then
                contentH = contentH + 10      -- 标题前置留白
                offsets[idx] = contentH
                contentH = contentH + 18
            else
                offsets[idx] = contentH
                contentH = contentH + 18
            end
        end

        -- 滚动范围与滚动条显隐
        local maxScroll = math.max(0, contentH - SCROLL_VIEWPORT_H)
        if scrollOffset > maxScroll then scrollOffset = maxScroll end
        if scrollOffset < 0 then scrollOffset = 0 end
        sliderUpdating = true
        uiFrame.scrollSlider:SetMinMaxValues(0, maxScroll)
        uiFrame.scrollSlider:SetValue(scrollOffset)
        sliderUpdating = false
        uiFrame.scrollSlider:SetShown(maxScroll > 0)

        -- 第二遍：把可视区内的项映射到行池
        local rowIndex = 0
        for idx, item in ipairs(items) do
            local itemTop = offsets[idx] - scrollOffset   -- 相对可视区顶部的位置（0 起）
            if itemTop + 18 > 0 and itemTop < SCROLL_VIEWPORT_H then
                rowIndex = rowIndex + 1
                if rowIndex > SPELL_ROW_COUNT then break end
                local row = uiFrame.spellRows[rowIndex]

                if item.header then
                    -- 分组标题：批量复选框 + 职业名 + 分割线
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", 12, -itemTop)
                    row:SetSize(310, 18)
                    row.cb:Show()
                    row.line:Show()
                    local allEnabled = true
                    for _, k in ipairs(item.keys) do
                        if not IsSpellEnabled(k) then allEnabled = false break end
                    end
                    row.cb:SetChecked(allEnabled)
                    row.cb:SetScript("OnClick", function(self)
                        local target = self:GetChecked()
                        for _, k in ipairs(item.keys) do
                            SetSpellEnabled(k, target)
                        end
                        RefreshActivityUI()
                    end)
                    row.text:ClearAllPoints()
                    row.text:SetPoint("LEFT", row.cb, "RIGHT", 4, 0)
                    row.text:SetText("|cffffd200" .. item.header .. "|r")
                else
                    -- 技能行（同名多等级已合并）：缩进显示
                    -- 打勾 = 该项所有等级都启用；点击 = 全等级一起开/关
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", 28, -itemTop)
                    row:SetSize(296, 18)
                    row.cb:Show()
                    row.line:Hide()
                    local allEnabled = true
                    for _, k in ipairs(item.keys) do
                        if not IsSpellEnabled(k) then allEnabled = false break end
                    end
                    row.cb:SetChecked(allEnabled)
                    row.cb:SetScript("OnClick", function(self)
                        local target = self:GetChecked()
                        for _, k in ipairs(item.keys) do
                            SetSpellEnabled(k, target)
                        end
                    end)
                    row.text:ClearAllPoints()
                    row.text:SetPoint("LEFT", row.cb, "RIGHT", 6, 0)
                    row.text:SetText(item.label)
                end
                row:Show()
            end
        end
        -- 隐藏未使用的行
        for i = rowIndex + 1, SPELL_ROW_COUNT do
            uiFrame.spellRows[i]:Hide()
        end
        return
    end

    -- ============ Tab1：活跃度榜单 ============
    if not IsActivityEnabled then
        uiFrame.status:SetText("|cffff0000模块已关闭|r —— /csa live on 开启")
        for i = 1, 25 do uiFrame.rows[i]:SetText("") end
        return
    end
    local rows, totalTime = BuildActivityRows()
    uiFrame.status:SetText(string.format("战斗时长 %d 秒%s · 仅团本内统计",
        totalTime, inCombat and " · |cff00ff00战斗中|r" or ""))
    if #rows == 0 then
        uiFrame.rows[1]:SetText("|cff888888暂无数据：进团本战斗后自动统计|r")
        for i = 2, 25 do uiFrame.rows[i]:SetText("") end
        return
    end
    for i = 1, 25 do
        local r = rows[i]
        if r then
            local color = r.pct >= 90 and "|cff00ff00" or (r.pct >= 70 and "|cffffff00" or "|cffff0000")
            uiFrame.rows[i]:SetText(string.format("%2d. %s%5.1f%%|r  %s |cff888888(%ds·死%d次)|r",
                i, color, r.pct, ClassColoredName(r.name, r.class), r.active, r.deaths))
        else
            uiFrame.rows[i]:SetText("")
        end
    end
end

uiFrame:SetScript("OnShow", function()
    TryClaimAnnouncer()   -- 团长没装插件时，第一个打开 UI 的人认领为唯一广播员
    SelectActivityTab(currentTab)
    if uiTicker then uiTicker:Cancel() end
    uiTicker = C_Timer.NewTicker(2, RefreshActivityUI)
end)
uiFrame:SetScript("OnHide", function()
    if uiTicker then uiTicker:Cancel() uiTicker = nil end
end)

ToggleActivityUI = function()
    if uiFrame:IsShown() then uiFrame:Hide() else uiFrame:Show() end
end
