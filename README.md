# Lexi

一个轻量的 macOS 菜单栏中英词典。点菜单栏图标 → 输入单词 → 看释义。

- **混合引擎**:优先用 macOS 内置的「简体中文 – English」双语词典给出完整释义(多义项 / 词性 / 音标);词典查不到时,自动用 Apple 的**离线**翻译引擎兜底。
- **中英自动识别**:输中文查英文,输英文查中文。
- **无需 API key、无需联网**(语言包首次下载除外),常驻菜单栏,不占 Dock。

要求:Apple Silicon,macOS 15+。

---

## 构建

```bash
./build.sh
```

生成 `Lexi.app`。本机运行:

```bash
open Lexi.app
```

菜单栏会出现一个书本图标,点开即可查词。退出:点开弹窗右下角的「退出」。

## 拷到另一台 MacBook 使用

1. 把 `Lexi.app` 压缩后 AirDrop / 拷贝过去(对方需 Apple Silicon + macOS 15+)。
2. 首次打开会被 Gatekeeper 拦(因为没有付费开发者签名)。**在 Finder 里右键 `Lexi.app` → 打开 → 再点「打开」** 即可。
   - 或者用终端放行:`xattr -dr com.apple.quarantine /路径/Lexi.app`
3. 建议在系统自带的**「词典」App → 设置**里勾选「简体中文 – English」词典,可获得最完整的释义。
   - 没勾也能用,只是会走 Apple 翻译兜底,释义没那么详细。

## 目录结构

```
Package.swift              SwiftPM 配置
Sources/CDictionary/       C shim:读取系统内置双语词典 (DictionaryServices)
Sources/Lexi/              SwiftUI 菜单栏 App
  LexiApp.swift            @main + MenuBarExtra
  ContentView.swift        弹窗 UI + Apple 翻译兜底
  Translator.swift         词典封装 + 中英方向判断
Resources/Info.plist       .app bundle 配置
build.sh                   编译 + 打包 + ad-hoc 签名
```
