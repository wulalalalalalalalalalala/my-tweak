# LCForcePlayback

一个给 LiveContainer 用的小插件（tweak）：把游戏里的音频会话类别强制改成 `AVAudioSessionCategoryPlayback`，让手机静音时游戏照样出声。

**没有 Mac 也能编译**——用 GitHub Actions 云端编译，或用 Windows 自带的 WSL。两种方式都不需要 Mac。

## 一、它能解决什么

iOS 上「静音键能不能静音某个 App」取决于 App 自己声明的音频会话类别：

- 默认类别 `soloAmbient` / `ambient`：静音键一拨就没声音。
- `playback`：声明"声音是核心功能"，静音键不起作用，只受媒体音量控制。

你正常装的游戏在启动代码里设过 `playback`；同一个 IPA 放进 LiveContainer 后，这套设置因为容器环境（宿主进程共享音频会话、启动流程被接管）没生效，退回默认类别，于是静音就被掐掉了。这个插件就是在该 App 里把类别重新强制成 `playback`。

## 二、编译出 .dylib（三选一）

### 方案 A：GitHub Actions 云编译（推荐，完全不用装环境）

编译 iOS 插件需要 Linux/Mac 环境，但 GitHub 免费提供了云端 Linux 机器，配置好让它自动编译，编译完把 `.dylib` 作为下载包给你。

1. 注册/登录 GitHub（https://github.com）。
2. 点右上角 `+` → **New repository**，仓库名随意（比如 `my-tweak`），选 **Public**（公开仓库免费），勾选 **Add a README file**，然后 **Create repository**。
3. 把本文件夹里的**全部文件**（包括隐藏的 `.github` 文件夹）上传到这个仓库：
   - 进入仓库页面 → **Add file** → **Upload files**。
   - 在本地文件夹里全选所有文件（Windows 上要先在资源管理器点"查看 → 显示 → 隐藏的项目"才能看到 `.github` 文件夹），拖进上传框。
   - 点 **Commit changes**。
4. 上传后，Actions 会自动开始编译。点仓库顶部的 **Actions** 标签，会看到一个叫 `Build LCForcePlayback` 的任务正在跑（黄点）或已完成（绿勾）。
   - 如果没自动触发：点进该任务 → 右上角 **Run workflow** → 绿色按钮 **Run workflow** 手动触发一次。
5. 编译完成后，点进这次运行记录，页面最下方 **Artifacts** 区域会有 `LCForcePlayback-dylib`，点它下载（是个 zip），解压得到 `LCForcePlayback.dylib`。

> 如果任务显示红叉（失败）：点进去看日志，把报错内容发给我，我帮你改源码或配置。

### 方案 B：WSL 本地编译（Windows 自带 Linux，不用 GitHub）

1. 以管理员身份打开 PowerShell，执行 `wsl --install`，重启电脑（装的是 Ubuntu）。
2. 打开 Ubuntu 终端，依次执行：

   ```bash
   sudo apt update && sudo apt install -y fakeroot git perl unzip build-essential curl
   bash -c "$(curl -fsSL https://raw.githubusercontent.com/theos/theos/master/bin/install-theos)"
   ```

3. 把 `ignore-mute-tweak` 文件夹复制到 WSL 的 home 目录（在 WSL 里 `/home/你的用户名/`，对应 Windows 的 `\\wsl$\Ubuntu\home\你的用户名\`）。
4. 进入目录并编译：

   ```bash
   cd ~/ignore-mute-tweak
   make
   ```

5. 产物在 `.theos/obj/debug/LCForcePlayback.dylib`。用 `cp` 拷回 Windows 能访问的地方，比如 `/mnt/c/Users/你的用户名/Desktop/`。

### 方案 C：Mac + Theos（如果你后来有了 Mac）

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/theos/theos/master/bin/install-theos)"
cd ignore-mute-tweak && make
```

产物同样在 `.theos/obj/debug/LCForcePlayback.dylib`。

## 三、在 LiveContainer 里给单个游戏挂上

按 LiveContainer 官方插件流程（在主蓝色 LiveContainer 里操作，且目标游戏需为私有 App）：

1. 打开 LiveContainer → 底部 **Tweaks（插件）** 标签。
2. 点右上角 `+` → **New Folder（新建文件夹）**，命名比如 `Force Sound`。
3. 进入刚建的文件夹 → `+` → **Import Tweak（导入插件）** → 选 `LCForcePlayback.dylib`。
4. LiveContainer 会自动签名；如果没生效，点插件页的 **Sign** 手动重签一次。
5. 回到 **Apps** 标签 → 长按你的游戏 → **Settings（设置）** → **Tweak Folder（插件文件夹）** → 选 `Force Sound`。
6. 启动游戏，拨到静音测试。

注意：

- 只给这一个游戏挂，别放全局 Tweaks 根目录，否则所有 App 都会被强制改成 playback（包括语音类 App，可能影响录音）。
- 共享 App（Shared App）的 Tweak Folder 是只读的，要先转成私有 App 再设置，设完可以转回去，插件仍会加载。
- 如果游戏连 TweakLoader 都禁用了（设置里 "Don't Inject/Load TweakLoader"），需要在该 App 设置里打开。

## 四、验证是否生效

进游戏后拨静音键：

- 有声 → 成功。
- 还是没声 → 按这个顺序排查：
  1. 插件是否被签名（Tweaks 页 Sign 一下）。
  2. 游戏设置里的 Tweak Folder 是否指向了对应文件夹。
  3. 换最新版 LiveContainer（stable 或 nightly）重试。
  4. 有些游戏用非 Objective-C 引擎（Unity IL2CPP 等）自己管音频，不经过 AVAudioSession，这种插件帮不上——那就只能关静音玩，或把 IPA 单独签名安装（不走容器）。

## 五、源码说明

- `Tweak.xm`：核心逻辑。Hook `AVAudioSession` 的 4 个 `setCategory` 变体，把类别强制换成 `playback`；同时在 App 启动和回到前台时主动设置一次，兼顾"游戏自己根本不设类别"的情况。
- `Makefile` / `control`：Theos 构建配置。
- `.github/workflows/build.yml`：GitHub Actions 云编译配置，上传到 GitHub 后自动编译并产出 dylib。
