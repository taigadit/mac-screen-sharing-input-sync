# macOS 屏幕共享输入法同步工具

> **适用于：** Apple Mac、MacBook Air、MacBook Pro、Mac mini、iMac、Mac Studio、Mac Pro  
> **关键词：** macOS, 屏幕共享, 输入法, IME, VNC, Hammerspoon

解决 macOS 屏幕共享时，本机与远程输入法不同步的恼人问题。

## ⚠️ 先确认是否需要本工具

新版 macOS 屏幕共享已内置「同步键盘语言」功能。

请先检查：**屏幕共享 App → 设置**，看是否有此选项。

- ✅ **有这个选项** → 先试内置功能，正常就不需要本工具
- ⚠️ **开了还是不正常**（例如显示拼音，打出来却是英文）→ 关掉内置选项，改用本工具，两者不要同时开
- ❌ **找不到这个选项** → 你的 macOS 版本较旧，请使用本工具

**本工具适用于：**
- 本机或远程是旧版 macOS，没有内置同步功能
- 新版 macOS 已有内置功能，但同步不正常

## 问题描述

使用 macOS 内置屏幕共享时，输入法会出现以下情况：

| 本机输入法 | 远程输入法 | 实际输出 |
|-----------|-----------|---------|
| 英文 | 拼音 | 英文 ❌ |
| 拼音 | 英文 | 拼音 ❌ |
| 拼音 | 拼音 | 拼音 ✅ |

这是因为屏幕共享传送的是「本机输入法处理过的字符」，而不是原始按键。

## 功能特色

- ✅ **精确同步** — 直接指定输入法，切换后再确认一次
- ✅ **自动判断模式** — 根据远程的 macOS 版本与 macism 自动选择，也可以手动指定
- ✅ **SSH ControlMaster 加速** — 延迟只有 10-50ms
- ✅ **只在屏幕共享 focus 时触发** — 不影响其他工作
- ✅ **自动询问新主机** — 第一次连接时输入 SSH 信息，之后自动记住
- ✅ **远程锁定时会等待** — 解锁后自动补上同步
- ✅ **菜单栏管理** — 暂停/恢复、新增/编辑/删除主机

## 同步模式

默认是**自动判断**，一般不用设置。第一次点进某台主机的窗口时，工具会通过 SSH 检查远程，再选择模式：

| 远程情况 | 使用模式 |
|---------|---------|
| macOS 11 以上，有 macism | 🎯 macism |
| macOS 10.x，有 macism | 🖥️ 只切远端 |
| 没有可用的 macism | 🔄 Toggle |

| 模式 | 图标 | 说明 | 远程需求 |
|-----|------|------|---------|
| **macism** | 🎯 | 两边切到同一个输入法 | SSH + 授权 + macism |
| **只切远端** | 🖥️ | 本机固定英文，在窗口内切换输入法时只切远程。再切一次就回英文 | SSH + macism |
| **Toggle** | 🔄 | 发送 Ctrl+Space 切换，两边要先手动对齐 | SSH + 授权 |

**为什么旧系统要「只切远端」？** 我们实测从 macOS 27.2 连到 10.14.6 时，本机是注音就打不出字；本机保持英文、只把远程切到注音才正常。使用这个模式时，本机菜单栏会一直显示英文，请看远程画面的输入法图标。

**测试范围：** 远程只实测过 macOS 10.14.6 与 27.2，其他版本不保证。如果打不出字，请点菜单栏 ⌨️ → 主机 → ⚙️ 高级，手动改用其他模式。

## 系统需求

**本机（控制端）：**
- macOS 10.15 或更新版本
- Homebrew
- Hammerspoon

**远程（被控端）：**
- macOS 10.14 或更新版本
- 开启 SSH（远程登录）
- 授权辅助功能权限

---

## 安装步骤

### 步骤一：远程设置（在被控的 Mac 上操作）

#### 1. 开启 SSH（远程登录）

```
系统偏好设置 → 共享 → 勾选「远程登录」
```

记下显示的连接信息，例如 `ssh user@192.168.1.100`

#### 2. 授权辅助功能权限

SSH 执行 AppleScript 需要辅助功能权限：

```
系统偏好设置 → 安全性与隐私 → 隐私 → 辅助功能
```

1. 点左下角 🔒 解锁
2. 点「+」新增 `/usr/bin/osascript`
   - 按 `Cmd+Shift+G` 输入路径 `/usr/bin/`
   - 选择 `osascript`

或者新增「终端」App（/Applications/Utilities/Terminal.app）也可以。

#### 3. 测试辅助功能权限

在远程 Mac 上直接执行：

```bash
osascript -e 'tell application "System Events" to key code 49 using control down'
```

如果输入法有切换，表示权限设置成功。

---

### 步骤二：本机设置（在控制端 Mac 上操作）

#### 1. 安装 Hammerspoon

```bash
brew install --cask hammerspoon
```

#### 2. 下载配置文件

```bash
mkdir -p ~/.hammerspoon
curl -o ~/.hammerspoon/init.lua https://raw.githubusercontent.com/taigadit/mac-screen-sharing-input-sync/main/init.lua
```

#### 3. 设置 Hammerspoon 权限

1. 打开 Hammerspoon
2. 到「系统设置 → 隐私与安全性 → 辅助功能」
3. 允许 Hammerspoon

#### 4. 设置 SSH 免密码登录

```bash
# 生成密钥（如果还没有）
ssh-keygen -t ed25519

# 复制到远程主机（需输入远程密码一次）
ssh-copy-id user@远程IP
```

验证免密码登录：

```bash
ssh user@远程IP "echo ok"
```

如果直接显示 `ok` 不用输入密码，就成功了。

#### 5. 测试远程切换输入法

```bash
ssh user@远程IP "osascript -e 'tell application \"System Events\" to key code 49 using control down'"
```

如果远程输入法有切换，表示一切正常！

#### 6. 设置 SSH ControlMaster 加速（建议）

```bash
mkdir -p ~/.ssh/sockets
```

编辑 `~/.ssh/config`，加入：

```
Host *
    ControlMaster auto
    ControlPath ~/.ssh/sockets/%r@%h-%p
    ControlPersist 600
```

设置权限：

```bash
chmod 600 ~/.ssh/config
```

这可以把延迟从 200-500ms 降到 10-50ms。

#### 7. 加载 Hammerspoon 配置

点菜单栏 Hammerspoon 图标（🔨）→ Reload Config

---

### 步骤三（可选）：远程安装 macism

建议安装，才能精确同步。远程是 macOS 10.15 以上：

```bash
ssh user@远程IP
brew tap laishulu/homebrew
brew install macism
```

装好后点菜单栏 ⌨️ → 重新加载，工具会重新判断模式。

**注意：** macOS 10.14 (Mojave) 无法用 Homebrew 安装 macism，需要自行从[源代码](https://github.com/laishulu/macism)编译；没有 macism 时会使用 Toggle 模式。

---

## 使用方式

1. **打开屏幕共享**连接到远程 Mac
2. **点击屏幕共享窗口**（让它获得焦点）
3. **切换本机输入法**
4. 远程会自动同步！

### 第一次连接

第一次会弹出对话框：
1. 输入 SSH 连接信息（例如 `user@192.168.1.100`）
2. 工具自动判断同步模式
3. 设置会自动保存，下次不用再输入

### Toggle 模式注意事项

Toggle 模式是用 Ctrl+Space 切换，只能来回 toggle。

**重要：** 使用前请先手动对齐两边输入法（都切到英文或都切到拼音），之后就会保持同步。

如果之后没对齐：先从菜单栏暂停同步，把两边切成一样，再恢复同步。

### 菜单栏控制

菜单栏会出现 ⌨️ 图标，点开可以：
- ✅ 查看同步状态
- ⏸️ 暂停/恢复同步
- 📋 管理主机列表
- ➕ 新增主机
- ⚙️ 高级：手动指定同步模式

---

## 配置文件位置

- 主程序：`~/.hammerspoon/init.lua`
- 主机对应表：`~/.hammerspoon/hostmap.lua`

主机对应表格式：

```lua
return {
    ["MacBook 办公室"] = { ssh = "user@192.168.1.101", mode = "auto" },
    ["办公室 iMac"] = { ssh = "user@192.168.1.100", mode = "toggle" },
}
```

---

## 常见问题

### Q: 远程没有反应？

1. 确认 SSH 免密码登录正常：
   ```bash
   ssh user@远程IP "echo ok"
   ```

2. 确认远程已授权辅助功能：
   ```bash
   ssh user@远程IP "osascript -e 'tell application \"System Events\" to key code 49 using control down'"
   ```
   
   如果出现权限错误，请到远程的「系统偏好设置 → 安全性与隐私 → 辅助功能」新增 `osascript`。

3. 确认屏幕共享窗口是获得焦点的（点进去）

### Q: 输入法对不齐？

- **macism／只切远端**：会直接指定输入法，不用手动对齐
- **Toggle 模式**：使用前先手动对齐，之后就会同步

### Q: macism 安装失败？

用 Homebrew 安装需要 macOS 10.15 (Catalina) 以上。远程如果是 Mojave (10.14)，需要自行编译，或使用 Toggle 模式。

### Q: 延迟很长？

设置 SSH ControlMaster（见安装步骤），可以把延迟从 200-500ms 降到 10-50ms。

### Q: 如何暂时停用？

点菜单栏 ⌨️ 图标 → 暂停同步

### Q: 远程的输入法切换快捷键不是 Ctrl+Space？

编辑 `~/.hammerspoon/init.lua`，搜索 `key code 49`，macism 和 Toggle 模式各有一处：

```lua
key code 49 using
```

修改 key code 和 modifier：
- `49` = Space
- `50` = 反引号 `` ` ``
- `control down` 可改成 `{control down, option down}` 等

---

## 原理说明

### 为什么屏幕共享会有这个问题？

macOS 屏幕共享的键盘事件处理流程：

```
按下按键 → 本机输入法处理 → 传送处理结果到远程
```

远程收到的已经是处理过的字符，远程的输入法根本没机会处理。

### 解决方案

让两边输入法保持同步：

```
本机切换输入法
      ↓
Hammerspoon 检测到
      ↓
SSH 到远程执行切换指令
      ↓
远程输入法同步
      ↓
两边一致 ✅
```

---

## 授权条款

MIT License

---

**Developed by [Dajiade Co., Ltd.](https://www.dajiade.com)** (taigadit)
