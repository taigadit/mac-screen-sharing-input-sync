--[[
  macOS Screen Sharing Input Method Sync
  macOS 螢幕共享輸入法同步工具
  macOS 屏幕共享输入法同步工具
  macOS 画面共有入力同期ツール
  macOS 화면 공유 입력기 동기화 도구
  
  Version: 1.1
  Date: 2026.12.28
  
  Copyright (c) 2025-2026 Dajiade Co., Ltd.
  https://www.dajiade.com
  
  Licensed under MIT License
  
  GitHub: https://github.com/taigadit/mac-screen-sharing-input-sync
]]

--------------------------------------------------------------------------------
-- 設定區
--------------------------------------------------------------------------------

-- 版本資訊
local VERSION = "1.1"
local VERSION_DATE = "2026.12.28"
local COPYRIGHT = "© 2025-2026 Dajiade Co., Ltd."
local WEBSITE = "https://www.dajiade.com"
local LICENSE = "MIT License"

local sshCmd = "/usr/bin/ssh"
local menubar = nil
local enabled = true  -- 同步開關

-- 遠端 macism 的搜尋路徑（Apple Silicon 與 Intel 的 Homebrew 位置不同，由遠端自己找）
local remotePath = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
local sshTimeout = 10        -- 秒，SSH 卡住時強制結束
local alertInterval = 10     -- 秒，同一台主機的失敗提示間隔
local lockRetryInterval = 2  -- 秒，遠端鎖定時多久再檢查一次
local LOCKED_EXIT = 75       -- 遠端螢幕鎖定時的結束碼
local focusSettle = 0.4      -- 秒，剛切到視窗時的輸入法變動是系統自動切的，不算使用者切換

-- 每台主機的同步狀態：{ ["主機名"] = { remote, desired, task, lastAlert, locked, retryTimer } }
local syncStates = {}

-- 主機對應表：{ ["主機名"] = { ssh = "user@ip", mode = "auto"、"toggle"、"macism" 或 "remote" } }
local hostMap = {}

-- 設定檔路徑
local configDir = os.getenv("HOME") .. "/.hammerspoon"
local hostMapFile = configDir .. "/hostmap.lua"
local langFile = configDir .. "/sync_lang.txt"

-- 多語系支援：螢幕共享 App 名稱
local screenSharingNames = {
    "螢幕共享",           -- 繁體中文
    "屏幕共享",           -- 簡體中文
    "Screen Sharing",    -- English
    "画面共有",           -- 日本語
    "화면 공유",          -- 한국어
    "Partage d'écran",   -- Français
    "Bildschirmfreigabe", -- Deutsch
    "Compartir pantalla", -- Español
    "Condivisione Schermo", -- Italiano
}

-- 多語系支援：「所有連線」視窗標題
local allConnectionsTitles = {
    "所有連線",           -- 繁體中文
    "所有连接",           -- 簡體中文
    "All Connections",   -- English
    "すべての接続",       -- 日本語
    "모든 연결",          -- 한국어
    "Toutes les connexions", -- Français
    "Alle Verbindungen", -- Deutsch
    "Todas las conexiones", -- Español
    "Tutte le connessioni", -- Italiano
}

-- UI 文字（多國語言）
local i18n = {
    ["zh-Hant"] = {
        hostList = "📋 主機列表",
        noHosts = "（尚無主機）",
        addHost = "➕ 新增主機",
        reload = "🔄 重新載入",
        reloaded = "已重新載入",
        editSsh = "✏️ 編輯 SSH",
        advanced = "⚙️ 進階",
        delete = "🗑️ 刪除",
        added = "已新增",
        updated = "已更新",
        deleted = "已刪除",
        saved = "已儲存",
        addHostTitle = "新增主機",
        addHostMsg = "輸入主機名稱（螢幕共享視窗標題）:",
        addHostSshMsg = "輸入 SSH 連線資訊:",
        editHostTitle = "編輯主機",
        deleteHostTitle = "刪除主機",
        deleteHostMsg = "確定要刪除嗎？",
        notFoundTitle = "找不到主機對應",
        notFoundMsg = "請輸入 SSH 連線資訊\n格式：user@ip",
        next = "下一步",
        save = "儲存",
        cancel = "取消",
        delete_btn = "刪除",
        useToggle = "Toggle（Ctrl+Space）",
        useMacism = "macism（精確同步）",
        useRemote = "只切遠端（本機固定英文）",
        useAuto = "自動判斷",
        noMacism = "遠端沒有可用的 macism，改用 Toggle",
        syncing = "同步中",
        paused = "已暫停",
        pauseSync = "⏸️ 暫停同步",
        resumeSync = "▶️ 開始同步",
        syncEnabled = "同步已開啟",
        syncDisabled = "同步已暫停",
        syncFailed = "同步失敗",
        remoteLocked = "遠端已鎖定，解鎖後會自動同步",
        loaded = "螢幕共享輸入法同步工具已載入",
        mode = "模式：SSH（搭配 ControlMaster 更快）",
        clickMenubar = "點選單列 ⌨️ 圖示管理設定",
    },
    ["zh-Hans"] = {
        hostList = "📋 主机列表",
        noHosts = "（暂无主机）",
        addHost = "➕ 新增主机",
        reload = "🔄 重新加载",
        reloaded = "已重新加载",
        editSsh = "✏️ 编辑 SSH",
        advanced = "⚙️ 高级",
        delete = "🗑️ 删除",
        added = "已新增",
        updated = "已更新",
        deleted = "已删除",
        saved = "已保存",
        addHostTitle = "新增主机",
        addHostMsg = "输入主机名称（屏幕共享窗口标题）:",
        addHostSshMsg = "输入 SSH 连接信息:",
        editHostTitle = "编辑主机",
        deleteHostTitle = "删除主机",
        deleteHostMsg = "确定要删除吗？",
        notFoundTitle = "找不到主机对应",
        notFoundMsg = "请输入 SSH 连接信息\n格式：user@ip",
        next = "下一步",
        save = "保存",
        cancel = "取消",
        delete_btn = "删除",
        useToggle = "Toggle（Ctrl+Space）",
        useMacism = "macism（精确同步）",
        useRemote = "只切远端（本机固定英文）",
        useAuto = "自动判断",
        noMacism = "远端没有可用的 macism，改用 Toggle",
        syncing = "同步中",
        paused = "已暂停",
        pauseSync = "⏸️ 暂停同步",
        resumeSync = "▶️ 开始同步",
        syncEnabled = "同步已开启",
        syncDisabled = "同步已暂停",
        syncFailed = "同步失败",
        remoteLocked = "远程已锁定，解锁后会自动同步",
        loaded = "屏幕共享输入法同步工具已加载",
        mode = "模式：SSH（搭配 ControlMaster 更快）",
        clickMenubar = "点击菜单栏 ⌨️ 图标管理设置",
    },
    ["en"] = {
        hostList = "📋 Host List",
        noHosts = "(No hosts)",
        addHost = "➕ Add Host",
        reload = "🔄 Reload",
        reloaded = "Reloaded",
        editSsh = "✏️ Edit SSH",
        advanced = "⚙️ Advanced",
        delete = "🗑️ Delete",
        added = "Added",
        updated = "Updated",
        deleted = "Deleted",
        saved = "Saved",
        addHostTitle = "Add Host",
        addHostMsg = "Enter host name (Screen Sharing window title):",
        addHostSshMsg = "Enter SSH connection info:",
        editHostTitle = "Edit Host",
        deleteHostTitle = "Delete Host",
        deleteHostMsg = "Are you sure you want to delete?",
        notFoundTitle = "Host Not Found",
        notFoundMsg = "Please enter SSH connection info\nFormat: user@ip",
        next = "Next",
        save = "Save",
        cancel = "Cancel",
        delete_btn = "Delete",
        useToggle = "Toggle (Ctrl+Space)",
        useMacism = "macism (Exact Sync)",
        useRemote = "Remote only (local stays English)",
        useAuto = "Automatic",
        noMacism = "No working macism on the remote; using Toggle",
        syncing = "Syncing",
        paused = "Paused",
        pauseSync = "⏸️ Pause Sync",
        resumeSync = "▶️ Resume Sync",
        syncEnabled = "Sync enabled",
        syncDisabled = "Sync paused",
        syncFailed = "Sync failed",
        remoteLocked = "Remote is locked. Will sync after unlock",
        loaded = "Screen Sharing Input Sync loaded",
        mode = "Mode: SSH (faster with ControlMaster)",
        clickMenubar = "Click menubar ⌨️ icon to manage settings",
    },
    ["ja"] = {
        hostList = "📋 ホスト一覧",
        noHosts = "（ホストなし）",
        addHost = "➕ ホスト追加",
        reload = "🔄 再読み込み",
        reloaded = "再読み込み完了",
        editSsh = "✏️ SSH編集",
        advanced = "⚙️ 詳細設定",
        delete = "🗑️ 削除",
        added = "追加しました",
        updated = "更新しました",
        deleted = "削除しました",
        saved = "保存しました",
        addHostTitle = "ホスト追加",
        addHostMsg = "ホスト名を入力（画面共有ウィンドウのタイトル）:",
        addHostSshMsg = "SSH接続情報を入力:",
        editHostTitle = "ホスト編集",
        deleteHostTitle = "ホスト削除",
        deleteHostMsg = "本当に削除しますか？",
        notFoundTitle = "ホストが見つかりません",
        notFoundMsg = "SSH接続情報を入力してください\n形式: user@ip",
        next = "次へ",
        save = "保存",
        cancel = "キャンセル",
        delete_btn = "削除",
        useToggle = "Toggle（Ctrl+Space）",
        useMacism = "macism（正確な同期）",
        useRemote = "リモートのみ切替（ローカルは英字のまま）",
        useAuto = "自動判定",
        noMacism = "リモートで macism が使えないため Toggle を使用します",
        syncing = "同期中",
        paused = "一時停止",
        pauseSync = "⏸️ 同期を一時停止",
        resumeSync = "▶️ 同期を再開",
        syncEnabled = "同期が有効になりました",
        syncDisabled = "同期が一時停止されました",
        syncFailed = "同期に失敗しました",
        remoteLocked = "リモートはロック中です。解除後に自動で同期します",
        loaded = "画面共有入力同期ツールが読み込まれました",
        mode = "モード：SSH（ControlMaster使用で高速化）",
        clickMenubar = "メニューバーの ⌨️ をクリックして設定",
    },
    ["ko"] = {
        hostList = "📋 호스트 목록",
        noHosts = "（호스트 없음）",
        addHost = "➕ 호스트 추가",
        reload = "🔄 새로고침",
        reloaded = "새로고침됨",
        editSsh = "✏️ SSH 편집",
        advanced = "⚙️ 고급",
        delete = "🗑️ 삭제",
        added = "추가됨",
        updated = "업데이트됨",
        deleted = "삭제됨",
        saved = "저장됨",
        addHostTitle = "호스트 추가",
        addHostMsg = "호스트 이름 입력 (화면 공유 창 제목):",
        addHostSshMsg = "SSH 연결 정보 입력:",
        editHostTitle = "호스트 편집",
        deleteHostTitle = "호스트 삭제",
        deleteHostMsg = "정말 삭제하시겠습니까?",
        notFoundTitle = "호스트를 찾을 수 없음",
        notFoundMsg = "SSH 연결 정보를 입력하세요\n형식: user@ip",
        next = "다음",
        save = "저장",
        cancel = "취소",
        delete_btn = "삭제",
        useToggle = "Toggle (Ctrl+Space)",
        useMacism = "macism (정확한 동기화)",
        useRemote = "원격만 전환 (로컬은 영문 유지)",
        useAuto = "자동 판단",
        noMacism = "원격에서 macism을 사용할 수 없어 Toggle을 사용합니다",
        syncing = "동기화 중",
        paused = "일시정지",
        pauseSync = "⏸️ 동기화 일시정지",
        resumeSync = "▶️ 동기화 재개",
        syncEnabled = "동기화 활성화됨",
        syncDisabled = "동기화 일시정지됨",
        syncFailed = "동기화 실패",
        remoteLocked = "원격이 잠겨 있습니다. 잠금 해제 후 자동으로 동기화합니다",
        loaded = "화면 공유 입력 동기화 도구 로드됨",
        mode = "모드: SSH (ControlMaster로 더 빠르게)",
        clickMenubar = "메뉴바 ⌨️ 아이콘을 클릭하여 설정",
    },
}

-- 偵測系統語言
local function detectSystemLanguage()
    -- 優先使用偏好語言
    local langs = hs.host.locale.preferredLanguages() or {}
    local lang = langs[1] or ""
    local locale = hs.host.locale.current() or ""
    
    -- 檢查繁體中文（支援 zh-Hant, zh-Hant-TW, zh-TW, zh_Hant, zh_TW 等格式）
    if lang:find("zh%-Hant") or lang:find("zh%-TW") or lang:find("zh%-HK")
       or locale:find("zh_Hant") or locale:find("zh_TW") or locale:find("zh_HK") then
        return "zh-Hant"
    -- 檢查簡體中文
    elseif lang:find("zh%-Hans") or lang:find("zh%-CN")
       or locale:find("zh_Hans") or locale:find("zh_CN") then
        return "zh-Hans"
    -- 檢查日文
    elseif lang:find("^ja") or locale:find("ja") then
        return "ja"
    -- 檢查韓文
    elseif lang:find("^ko") or locale:find("ko") then
        return "ko"
    else
        return "en"
    end
end

-- 讀取使用者語言設定
local function loadLanguage()
    local f = io.open(langFile, "r")
    if f then
        local lang = f:read("*l")
        f:close()
        if lang and i18n[lang] then
            return lang
        end
    end
    return detectSystemLanguage()
end

-- 儲存使用者語言設定
local function saveLanguage(lang)
    local f = io.open(langFile, "w")
    if f then
        f:write(lang)
        f:close()
    end
end

-- 語言名稱對應
local langNames = {
    ["zh-Hant"] = "繁體中文",
    ["zh-Hans"] = "简体中文",
    ["en"] = "English",
    ["ja"] = "日本語",
    ["ko"] = "한국어",
}

local currentLang = loadLanguage()
local texts = i18n[currentLang] or i18n["en"]

-- 語言切換函數（使用前向宣告）
local switchLanguage

-- 顯示關於對話框
local function showAbout()
    local aboutText = [[
macOS Screen Sharing Input Method Sync

Version ]] .. VERSION .. [[ (]] .. VERSION_DATE .. [[)

]] .. COPYRIGHT .. [[
https://www.dajiade.com

]] .. LICENSE .. [[

]]
    
    hs.dialog.blockAlert(
        "About / 關於",
        aboutText,
        "OK"
    )
end

--------------------------------------------------------------------------------
-- 工具函數
--------------------------------------------------------------------------------

-- 找螢幕共享 App
local function findScreenSharingApp()
    for _, name in ipairs(screenSharingNames) do
        local app = hs.application.find(name)
        if app then return app end
    end
    return nil
end

-- 檢查是否為「所有連線」視窗
local function isAllConnectionsWindow(title)
    for _, t in ipairs(allConnectionsTitles) do
        if title == t then return true end
    end
    return false
end

-- 取得目前 focus 的螢幕共享視窗
local function getFocusedScreenSharingWindow()
    local focusedWindow = hs.window.focusedWindow()
    if not focusedWindow then return nil end
    
    local app = focusedWindow:application()
    if not app then return nil end
    
    local appName = app:name()
    
    -- 檢查是否是螢幕共享 App
    local isScreenSharing = false
    for _, name in ipairs(screenSharingNames) do
        if appName == name then
            isScreenSharing = true
            break
        end
    end
    
    if not isScreenSharing then return nil end
    
    -- 檢查是否是連線視窗（不是「所有連線」）
    local title = focusedWindow:title()
    if isAllConnectionsWindow(title) or title == "" then
        return nil
    end
    
    return focusedWindow
end

-- 取得模式圖示
local function getModeIcon(mode)
    if mode == "macism" then return "🎯" end
    if mode == "remote" then return "🖥️" end
    if mode == "toggle" then return "🔄" end
    return "✨"
end

-- 主機實際使用的模式；設為自動但還沒判斷出來時回傳 nil
-- detected 只留在記憶體，重新載入後會再判斷一次
local function modeOf(config)
    local mode = config.mode or "auto"
    if mode == "auto" then return config.detected end
    return mode
end

--------------------------------------------------------------------------------
-- 設定檔管理
--------------------------------------------------------------------------------

local function saveHostMap()
    local file = io.open(hostMapFile, "w")
    if file then
        file:write("return {\n")
        for name, config in pairs(hostMap) do
            file:write(string.format('    [%q] = { ssh = %q, mode = %q },\n', 
                name, config.ssh, config.mode or "auto"))
        end
        file:write("}\n")
        file:close()
    end
end

local function loadHostMap()
    local f = io.open(hostMapFile, "r")
    if f then
        f:close()
        local ok, loaded = pcall(dofile, hostMapFile)
        if ok and loaded then
            -- 相容舊格式
            for name, value in pairs(loaded) do
                if type(value) == "string" then
                    hostMap[name] = { ssh = value, mode = "auto" }
                else
                    hostMap[name] = value
                end
            end
        end
    end
end

--------------------------------------------------------------------------------
-- UI 功能
--------------------------------------------------------------------------------

local function addHost()
    local btn1, name = hs.dialog.textPrompt(
        texts.addHostTitle,
        texts.addHostMsg,
        "",
        texts.next, texts.cancel
    )
    if btn1 ~= texts.next or name == "" then return end
    
    local btn2, ssh = hs.dialog.textPrompt(
        texts.addHostTitle,
        texts.addHostSshMsg,
        "user@192.168.1.",
        texts.next, texts.cancel
    )
    if btn2 ~= texts.next or ssh == "" then return end
    
    hostMap[name] = { ssh = ssh, mode = "auto" }
    syncStates[name] = nil
    saveHostMap()
    updateMenu()
    hs.alert.show(texts.added .. ": " .. name)
end

local function editHostSsh(name)
    local config = hostMap[name]
    local btn, ssh = hs.dialog.textPrompt(
        texts.editHostTitle,
        "「" .. name .. "」",
        config.ssh,
        texts.save, texts.cancel
    )
    if btn == texts.save and ssh ~= "" then
        -- 換成新的一筆，舊連線還在跑的判斷結果就會作廢
        hostMap[name] = { ssh = ssh, mode = config.mode }
        syncStates[name] = nil
        saveHostMap()
        updateMenu()
        hs.alert.show(texts.updated .. ": " .. name)
    end
end

local function switchMode(name, newMode)
    hostMap[name] = { ssh = hostMap[name].ssh, mode = newMode }
    syncStates[name] = nil
    saveHostMap()
    updateMenu()
    hs.alert.show(name .. " → " .. getModeIcon(newMode) .. " " .. (newMode == "auto" and texts.useAuto or newMode))
end

local function deleteHost(name)
    local btn = hs.dialog.blockAlert(
        texts.deleteHostTitle,
        "「" .. name .. "」\n" .. texts.deleteHostMsg,
        texts.delete_btn, texts.cancel
    )
    if btn == texts.delete_btn then
        hostMap[name] = nil
        syncStates[name] = nil
        saveHostMap()
        updateMenu()
        hs.alert.show(texts.deleted .. ": " .. name)
    end
end

function updateMenu()
    local statusIcon = enabled and "✅" or "⏸️"
    local statusText = enabled and texts.syncing or texts.paused
    local toggleText = enabled and texts.pauseSync or texts.resumeSync
    
    local menuItems = {
        { title = statusIcon .. " " .. statusText, disabled = true },
        { title = toggleText, fn = function()
            enabled = not enabled
            -- 恢復同步時，視為使用者已手動對齊兩邊
            if enabled then syncStates = {} end
            updateMenu()
            hs.alert.show(enabled and texts.syncEnabled or texts.syncDisabled)
        end },
        { title = "-" },
        { title = texts.hostList, disabled = true },
    }
    
    -- 主機列表
    if next(hostMap) == nil then
        table.insert(menuItems, { title = texts.noHosts, disabled = true })
    else
        for name, config in pairs(hostMap) do
            local modeIcon = getModeIcon(modeOf(config))
            -- 模式平常自動判斷，要手動指定才進「進階」
            local modeMenu = {}
            for _, item in ipairs({
                { "auto", texts.useAuto .. (config.detected and " → " .. getModeIcon(config.detected) or "") },
                { "toggle", texts.useToggle },
                { "macism", texts.useMacism },
                { "remote", texts.useRemote },
            }) do
                local mode = item[1]
                table.insert(modeMenu, {
                    title = getModeIcon(mode) .. " " .. item[2],
                    checked = mode == (config.mode or "auto"),
                    fn = function() switchMode(name, mode) end
                })
            end
            table.insert(menuItems, {
                title = modeIcon .. " " .. name .. " → " .. config.ssh,
                menu = {
                    { title = texts.editSsh, fn = function() editHostSsh(name) end },
                    { title = texts.delete, fn = function() deleteHost(name) end },
                    { title = "-" },
                    { title = texts.advanced, menu = modeMenu }
                }
            })
        end
    end
    
    table.insert(menuItems, { title = "-" })
    table.insert(menuItems, { title = texts.addHost, fn = addHost })
    table.insert(menuItems, { title = "-" })
    table.insert(menuItems, {
        title = texts.reload,
        fn = function()
            loadHostMap()
            updateMenu()
            hs.alert.show(texts.reloaded)
        end
    })
    
    -- 語言切換子選單
    local langMenu = {}
    for langCode, langName in pairs(langNames) do
        local check = (langCode == currentLang) and "✓ " or "   "
        table.insert(langMenu, {
            title = check .. langName,
            fn = function() switchLanguage(langCode) end
        })
    end
    table.insert(menuItems, { title = "-" })
    table.insert(menuItems, { title = "🌐 Language / 語言", menu = langMenu })
    table.insert(menuItems, { title = "-" })
    table.insert(menuItems, { title = "ℹ️ About / 關於", fn = showAbout })
    
    menubar:setMenu(menuItems)
    menubar:setTitle(enabled and "⌨️" or "⌨️💤")
end

-- 切換語言（賦值給前向宣告的變數）
switchLanguage = function(lang)
    currentLang = lang
    texts = i18n[lang] or i18n["en"]
    saveLanguage(lang)
    updateMenu()
    hs.alert.show(langNames[lang])
end

local function askForHost(hostName)
    local button, ssh = hs.dialog.textPrompt(
        texts.notFoundTitle,
        "「" .. hostName .. "」\n" .. texts.notFoundMsg,
        "user@192.168.1.",
        texts.next, texts.cancel
    )
    
    if button == texts.next and ssh ~= "" then
        hostMap[hostName] = { ssh = ssh, mode = "auto" }
        saveHostMap()
        updateMenu()
        hs.alert.show(texts.saved .. ": " .. hostName)
        return hostMap[hostName]
    end
    return nil
end

--------------------------------------------------------------------------------
-- 輸入法同步
--------------------------------------------------------------------------------

-- Toggle 模式用的狀態：遠端只能在兩種輸入法之間來回切
-- 本機只有兩種輸入法時直接比對 ID；三種以上時只分「英文」與「輸入法」，
-- 這樣在注音、拼音之間切換不會誤送 Ctrl+Space
local function toggleState(sourceID)
    local methods = hs.keycodes.methods() or {}
    local layouts = hs.keycodes.layouts() or {}
    if #methods == 0 or #methods + #layouts <= 2 then return sourceID end
    if not hs.keycodes.currentMethod() or sourceID:find("%.Roman$") then
        return "latin"
    end
    return "ime"
end

local lastToggleState = toggleState(hs.keycodes.currentSourceID())

local function notifyFailure(hostName, state, detail)
    print("同步失敗 " .. hostName .. ": " .. detail)
    local now = hs.timer.secondsSinceEpoch()
    if state.lastAlert and now - state.lastAlert < alertInterval then return end
    state.lastAlert = now
    hs.alert.show("⚠️ " .. texts.syncFailed .. ": " .. hostName .. "\n" .. detail, 4)
end

-- 組出在遠端執行的指令
-- 鎖定畫面會強制使用英文，切換不會生效，所以先檢查，鎖定時什麼都不送
-- macism 切換失敗時仍會回報成功，所以切換後再讀一次確認
local function remoteCommand(mode, target)
    local script = 'PATH="' .. remotePath .. ':/usr/sbin:/sbin"; '
        .. 'ioreg -n Root -d1 | grep -q "IOConsoleLocked.* = Yes" && exit ' .. LOCKED_EXIT .. '; '
    if mode == "macism" or mode == "remote" then
        script = script .. 't="' .. target .. '"; '
            .. 'ok() { for i in 1 2 3 4 5; do [ "$(macism)" = "$t" ] && return 0; sleep 0.1; done; return 1; }; '
        if mode == "macism" then
            -- 新版 macOS 透過 SSH 執行 macism 時，可能只換選單列圖示，正在打字的 App 沒跟著換
            -- 所以先按遠端的切換鍵（上一個、再逐一往下），按完確認，都切不到才用 macism 指定
            script = script .. '[ "$(macism)" = "$t" ] && exit 0; '
                .. 'for m in "control down" "{control down, option down}" "{control down, option down}" "{control down, option down}"; do '
                .. 'osascript -e "tell application \\"System Events\\" to key code 49 using $m" >&2 || break; '
                .. 'ok && exit 0; done; '
        end
        script = script .. 'macism "$t" >&2 || exit $?; ok && exit 0; '
            .. 'echo "input source not changed" >&2; exit 1'
    else
        script = script .. "osascript -e 'tell application \"System Events\" to key code 49 using control down'"
    end
    return "/bin/sh -c '" .. script:gsub("'", "'\\''") .. "'"
end

local syncFocusedWindow

-- 自動判斷模式：查遠端的 macOS 版本，以及 macism 能不能執行
--   沒有可用的 macism → toggle
--   macOS 10.x → remote（本機是輸入法時，螢幕共享送過去的按鍵在舊系統打不出字）
--   macOS 11 以上 → macism
-- 只實測過 10.14.6 與 27.2，其他版本若打不出字，可在「進階」手動指定
local function detectMode(hostName, config, previous)
    if config.detecting then return end

    local cmd = "/bin/sh -c 'PATH=\"" .. remotePath .. "\"; sw_vers -productVersion; "
        .. "[ -n \"$(macism 2>/dev/null)\" ] && echo macism; exit 0'"
    local timer
    local timedOut = false
    local task = hs.task.new(sshCmd, function(exitCode, stdOut, stdErr)
        if timer then timer:stop() end
        config.detecting = nil
        -- 判斷期間設定被改過，結果作廢
        if hostMap[hostName] ~= config then return end

        local major = tonumber((stdOut or ""):match("(%d+)%.%d+"))
        if exitCode ~= 0 or timedOut or not major then
            notifyFailure(hostName, config, timedOut and "SSH timeout"
                or (stdErr or ""):match("([^\r\n]+)%s*$")
                or ("exit " .. tostring(exitCode)))
            return
        end

        if not stdOut:find("macism") then
            config.detected = "toggle"
            hs.alert.show("🔄 " .. hostName .. ": " .. texts.noMacism, 4)
        else
            config.detected = major <= 10 and "remote" or "macism"
        end
        print("自動判斷 " .. hostName .. ": macOS " .. major .. " → " .. config.detected)
        syncStates[hostName] = nil
        updateMenu()
        syncFocusedWindow(previous, false)
    end, { "-o", "BatchMode=yes", "-o", "ConnectTimeout=5", config.ssh, cmd })

    config.detecting = task
    if not task or not task:start() then
        config.detecting = nil
        notifyFailure(hostName, config, "ssh")
        return
    end
    timer = hs.timer.doAfter(sshTimeout, function()
        timedOut = true
        task:terminate()
    end)
end

-- 本機的英文鍵盤，remote 模式用
local function baseSource()
    local layouts = hs.keycodes.layouts(true) or {}
    for _, id in ipairs(layouts) do
        if id == "com.apple.keylayout.ABC" then return id end
    end
    return layouts[1] or "com.apple.keylayout.ABC"
end

-- 把遠端同步到 state.desired。每台主機一次只跑一個 SSH，
-- 執行期間再切換只更新 desired，結束後補送，避免漏送或順序顛倒
local function pushState(hostName, hostConfig, state)
    if state.task or state.remote == state.desired then return end

    local target = state.desired
    local mode = modeOf(hostConfig)
    local cmd = remoteCommand(mode, target)

    local timer
    local timedOut = false
    local task = hs.task.new(sshCmd, function(exitCode, _, stdErr)
        if timer then timer:stop() end
        state.task = nil
        -- 執行期間設定被改過或重新對齊，這次的結果作廢
        if syncStates[hostName] ~= state then return end

        if exitCode == 0 and not timedOut then
            state.remote = target
            state.lastAlert = nil
            state.locked = false
            if enabled then pushState(hostName, hostConfig, state) end
        elseif exitCode == LOCKED_EXIT then
            if not state.locked then
                state.locked = true
                hs.alert.show("🔒 " .. hostName .. ": " .. texts.remoteLocked, 3)
            end
            -- 視窗還在前景就繼續等；離開後由切回視窗的事件接手
            if state.retryTimer then state.retryTimer:stop() end
            state.retryTimer = hs.timer.doAfter(lockRetryInterval, function()
                if syncStates[hostName] == state then
                    syncFocusedWindow(lastToggleState, false)
                end
            end)
        else
            local detail = timedOut and "SSH timeout"
                or (stdErr or ""):match("([^\r\n]+)%s*$")
                or ("exit " .. tostring(exitCode))
            notifyFailure(hostName, state, detail)
        end
    end, { "-o", "BatchMode=yes", "-o", "ConnectTimeout=5", hostConfig.ssh, cmd })

    state.task = task
    if not task or not task:start() then
        state.task = nil
        notifyFailure(hostName, state, "ssh")
        return
    end
    timer = hs.timer.doAfter(sshTimeout, function()
        timedOut = true
        task:terminate()
    end)
    print("同步 [" .. mode .. "] " .. hostName .. ": " .. target)
end

-- 從視窗標題取得主機名稱
local function hostNameOf(window)
    local title = window:title()
    return title:match("^(.-)%s*–") or title
end

-- 同步目前 focus 的螢幕共享視窗
-- previous：切換前的 Toggle 狀態，第一次同步時當作遠端的起點
-- askIfUnknown：遇到沒設定過的主機是否跳出詢問
syncFocusedWindow = function(previous, askIfUnknown)
    if not enabled then return end

    local focusedWindow = getFocusedScreenSharingWindow()
    if not focusedWindow then return end

    local hostName = hostNameOf(focusedWindow)
    local hostConfig = hostMap[hostName]
    if not hostConfig and askIfUnknown then
        hostConfig = askForHost(hostName)
    end
    if not hostConfig then return end

    local current = hs.keycodes.currentSourceID()
    local mode = modeOf(hostConfig)
    if not mode then
        detectMode(hostName, hostConfig, previous)
        return
    end
    local isToggle = mode == "toggle"

    local state = syncStates[hostName]
    if not state then
        state = { remote = isToggle and previous or nil }
        syncStates[hostName] = state
    end

    if mode == "remote" then
        -- 本機固定英文；遠端維持 handleRemoteSwitch 決定的輸入法，第一次從英文開始
        local base = baseSource()
        state.desired = state.desired or base
        if current ~= base then hs.keycodes.currentSourceID(base) end
    else
        state.desired = isToggle and toggleState(current) or current
    end
    pushState(hostName, hostConfig, state)
end

-- 目前 focus 的螢幕共享視窗，用來分辨「使用者切換」與「切視窗時系統自動切換」
local focusedID = nil
local focusedAt = 0

-- remote 模式：使用者在視窗內切到輸入法時，改切遠端
-- 遠端已經是同一個輸入法就切回英文
local function handleRemoteSwitch()
    if not enabled then return end
    local window = getFocusedScreenSharingWindow()
    if not window then return end
    local hostName = hostNameOf(window)
    local hostConfig = hostMap[hostName]
    if not hostConfig or modeOf(hostConfig) ~= "remote" then return end

    local current = hs.keycodes.currentSourceID()
    local base = baseSource()
    if current == base then return end
    if window:id() ~= focusedID or hs.timer.secondsSinceEpoch() - focusedAt < focusSettle then return end

    local state = syncStates[hostName] or {}
    syncStates[hostName] = state
    state.desired = state.desired == current and base or current
end

-- 切換輸入法時同步
hs.keycodes.inputSourceChanged(function()
    local previous = lastToggleState
    lastToggleState = toggleState(hs.keycodes.currentSourceID())
    handleRemoteSwitch()
    syncFocusedWindow(previous, true)
end)

-- 切回螢幕共享視窗時，補上在其他視窗切換過的輸入法
-- 用全域變數保留，避免被回收
screenSharingFilter = hs.window.filter.new(screenSharingNames)
screenSharingFilter:subscribe(hs.window.filter.windowFocused, function(window)
    focusedID = window and window:id()
    focusedAt = hs.timer.secondsSinceEpoch()
    syncFocusedWindow(lastToggleState, false)
end)
screenSharingFilter:subscribe(hs.window.filter.windowUnfocused, function()
    focusedID = nil
end)

--------------------------------------------------------------------------------
-- 初始化
--------------------------------------------------------------------------------

loadHostMap()
do
    local window = getFocusedScreenSharingWindow()
    focusedID = window and window:id()
end
menubar = hs.menubar.new()
updateMenu()

print("===========================================")
print("  " .. texts.loaded)
print("  " .. texts.mode)
print("  " .. texts.clickMenubar)
print("===========================================")