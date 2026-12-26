# Aicy DeepSeek（LSPosed 模块）

让魅族 Aicy 语音（`com.meizu.voiceassistant`）接入 DeepSeek：问什么都能用大模型回答，
答案会显示在 Aicy 界面并由 TTS 播报。支持人设卡、无限上下文、余额查询、本地音视频播放。

> **作者：RTSfire**  ·  **AI 协作：DeepSeek**  ·  **版本：1.1.0**  ·  **许可：MIT**

---

## 特性

| 功能 | 说明 |
| --- | --- |
| DeepSeek 问答 | 聊天 / 开放问答 / 搜索 / 百科类问题交给 DeepSeek，答案走 Aicy 原生 `ChatHandler` 显示与播报 |
| 人设卡 | 内置「默认 / 翻译官 / 猫娘」三张，可自建、编辑、删除、一键切换 |
| 无限上下文 | 保留全部历史；超出字符预算时自动把更早话题压成摘要，长对话不丢信息 |
| 余额查询 | 语音查询 DeepSeek / Moonshot(Kimi) / 硅基流动 / OpenRouter 余额（只读接口） |
| 本地播放 | 模糊搜索本机音视频并调用系统播放器，音频、视频可分别指定播放器 |
| 播报增强 | 默认离线讯飞；可选百度在线合成，改善机械音色 |
| 原生保留 | 天气、闹钟、地图、打开应用、原生“播放音乐”等设备指令仍走 Aicy 原生 |

设置界面为 Material Design 风格：卡片分区、圆角输入框、底部固定保存栏、已保存/未保存状态提示。

## 环境要求

- 已 root 的魅族Flyme手机（实测：魅族 16th Plus，Android 10 / API 29 / arm64-v8a / Flyme9beta）
- Magisk + LSPosed（Xposed API 82+）
- 可访问 `api.deepseek.com`（余额功能需访问各平台开放接口）

## 安装

1. 安装 `release/AicyDeepSeek-1.1.0.apk`。
   Flyme 拦截普通 `adb install` 时，可用 root 安装：
   ```bash
   adb push AicyDeepSeek-1.1.0.apk /data/local/tmp/
   adb shell su -c 'pm install -r -g /data/local/tmp/AicyDeepSeek-1.1.0.apk'
   ```
2. 打开「Aicy DeepSeek」，填写 DeepSeek API Key，点“测试连接”，再点“保存配置”。
3. 在 LSPosed 管理器中启用模块，作用域勾选「Aicy 语音」。
4. 强制停止 Aicy 后重新唤起（或重启手机）让模块生效。

修改配置后重新唤起一次 Aicy 即可，无需重启手机（模块配置缓存约 2 秒）。

## 使用示例

```text
“介绍一下量子计算”                 → DeepSeek 回答并播报
“它有什么应用”                     → 承接上一轮上下文
“用翻译官模式：今天天气不错”        → 切换人设卡后只输出英文翻译
“DeepSeek 还剩多少余额”            → 查询余额
“查询所有平台余额”                 → 查询已填 Key 的所有平台
“播放本地音乐 稻香”                → 模糊搜索并播放本机音乐
“播放本地视频 录音”                → 播放本机视频
“列出本地视频”                     → 列出匹配文件
```

## 人设卡

设置页的「人设卡」区域可以保存多套系统提示词：

- 点卡片切换当前生效的人设，`编辑` / `删除` 管理单张卡，`＋ 新建人设` 新增。
- 内置三张：
  - **默认**：常规口语化助手，纯文本、150 字内。
  - **翻译官**：中英互译，只说译文。
  - **猫娘**：撒娇语气、句尾带“喵”，适合闲聊。
- 修改后点“保存配置”，重新唤起 Aicy 生效。
- 旧版本的单条“系统提示词”升级后会自动成为「默认」卡的内容，不会丢失。

## 无限上下文

- 默认开启。Aicy 进程存活期间保留全部历史，不再限制轮数。
- 每次请求按“历史字符预算”（默认 24000）携带最近对话；超出预算时，更早的话题会
  压缩成一段“之前聊过……”摘要一起发送，保证长对话不丢关键信息、也不超出模型上限。
- 关闭后回到“最近 N 轮”模式（0-30 轮，0 = 不记忆）。
- 余额、本地播放这类本地回答也会计入上下文，可追问“刚才放的是哪首歌”。
- 上下文只存在内存中：Aicy 被关闭或进程被回收后自动清空，不会串到下一次打开。

## 余额查询（多平台）

| 平台 | 接口 | Key |
| --- | --- | --- |
| DeepSeek | `GET /user/balance` | 复用聊天 API Key |
| Moonshot / Kimi | `GET /v1/users/me/balance` | 设置里单独填写 |
| 硅基流动 | `GET /v1/user/info` | 设置里单独填写 |
| OpenRouter | `GET /api/v1/credits` | 设置里单独填写 |

不指定平台时默认查 DeepSeek；说“所有平台”时只查已填写 Key 的平台。
“支付宝余额”“话费余额”等生活类余额不会被拦截，交给 Aicy 原生处理。

## 本地音视频播放

- 支持模糊搜索：只说音乐名的一部分、音轨号（如“03”）也能命中。
- 默认调用系统默认播放器；也可在设置里为音频、视频分别指定播放器。
- 文件通过 MediaStore 打开，未入库的会先触发媒体扫描；失败时回退只读文件通道。
- 可配置搜索目录（每行一个），留空使用默认音乐/下载/视频/相册等目录。

## 播报说明

- 默认使用**离线讯飞 TTS**（`forceOfflineTts` 默认开启）。原因是魅族在线 TTS
  （`ws://ttsvoice.meizu.com/ws/v1`）目前服务端返回 `Gateway:GRPC_ERROR`，客户端无法修复。
- 离线音色偏机械，可在设置里开启可选项“回答使用在线自然语音”（百度合成，默认关闭）。
  只替换插件自己生成的回答；合成失败会自动回退离线，保证一定有声音。
- 语速 1-8（默认 5），仅对在线语音生效。

## 配置项

| 配置 | 默认 | 说明 |
| --- | --- | --- |
| 启用模块 | 开 | 关闭后 Aicy 完全恢复原生 |
| API Key / Base URL / 模型 | `deepseek-chat` | 兼容 OpenAI 协议的接口均可 |
| 最大 tokens | 500 | 1-8000 |
| Temperature | 0.7 | 0-2 |
| 回答最大字数 | 300 | 0 = 不截断 |
| 无限上下文 | 开 | 保留全部历史 + 预算裁剪 |
| 历史字符预算 | 24000 | 2000-200000（无限模式） |
| 普通模式轮数 | 6 | 0-30（关闭无限模式时生效） |
| 接管范围 | 全开 | CHAT / OPENQA / SEARCH / BAIKE |
| 强制离线 TTS | 开 | 在线 TTS 故障时的兜底 |
| 在线自然语音 | 关 | 百度合成，失败回退离线 |
| 余额查询 | 开 | 多平台只读接口 |
| 本地播放 | 开 | 模糊搜索 + 系统播放器 |

## 构建

依赖：

- Android SDK build-tools（aapt2、d8、zipalign、apksigner）
- `android.jar`（platform 35）
- Xposed API 82 jar（仅编译，不打包，路径可用 `XPOSED_API_JAR` 覆盖）

```bash
./build.sh      # 调试构建 → AicyDeepSeek.apk
./release.sh    # 发布构建 → release/AicyDeepSeek-1.1.0.apk + SHA256 + README + LICENSE
```

发布目录 `release/` 里包含：APK、`*.apk.sha256` 校验文件、README 和 LICENSE，
可直接整目录分享。

签名使用项目内 `debug.keystore`（首次自动生成，CN=Aicy DeepSeek），
`release.sh` 会校验签名并输出 SHA256。

## 调试

```bash
# 查看模块日志
adb logcat | grep AicyDeepSeek

# 用文字模拟一次提问（无需麦克风）
adb shell am broadcast -a com.meizu.voiceassistant.action.TEST_CASE \
  -n com.meizu.voiceassistant/com.meizu.voiceassistant.broadcast.TestCaseReceiver \
  --es text "介绍一下量子计算"

# 查看模块读取到的配置（root）
adb shell su -c 'content query --uri content://com.rtsfire.aicydeepseek.config'
```

设置里的“调试：不请求网络，直接返回模拟回答”可用于验证 Aicy 显示与播报链路。

## 目录结构

```text
src/com/rtsfire/aicydeepseek/
  MainHook.java      # LSPosed 入口：拦截、余额/媒体分流、注入 ChatModel、离线 TTS hook
  SettingsActivity.java  # Material 设置页（人设卡、上下文、余额、播放器…）
  Config.java        # 配置结构与内置人设卡
  ConfigStore.java   # 配置 JSON 持久化
  ConfigProvider.java# 只读配置 ContentProvider（Aicy 进程读取）
  ConfigReader.java  # Aicy 进程内的配置读取（带缓存）
  DeepSeekClient.java# Chat Completions 客户端（支持历史与摘要）
  ChatMemory.java    # 进程内对话记忆 + 无限上下文
  BalanceClient.java # 多平台余额查询
  LocalMedia.java    # 本地音视频搜索/模糊匹配
  MediaOpener.java   # 调用系统播放器
  OnlineTts.java     # 可选的百度在线合成播报
res/                 # Material 布局、主题、drawable
```

## 隐私

- API Key 只保存在本机 `SharedPreferences`，通过只读 ContentProvider 提供给 Aicy 进程
  （仅允许 system / root / 模块自身读取）。
- 问答请求直连你填写的 Base URL（默认 `api.deepseek.com`），不经过任何第三方服务器。
- 余额查询只调用各平台官方只读接口，不消耗模型额度。
- 模块不收集、不上传任何个人数据。

## 许可

本项目使用 **MIT License**，全文见 [`LICENSE`](LICENSE)。

```text
MIT License

Copyright (c) 2026 RTSfire
```

简单说：你可以自由使用、修改、分发，甚至商用，但必须保留版权与许可声明；
软件按“原样”提供，不附带任何担保。第三方平台（DeepSeek、魅族 TTS、各余额接口等）
仍受其各自服务条款约束，不在本许可范围内。

## 免责声明

本项目为非官方个人作品，与魅族、DeepSeek 无隶属关系。第三方接口（TTS、余额、模型）
可能随时调整或失效；请遵守各平台服务条款，使用风险自负。

## 更新日志

### 1.1.0
- 新增人设卡：可保存多套系统提示词，内置「默认 / 翻译官 / 猫娘」
- 新增无限上下文模式（默认开启），超预算自动生成早期话题摘要
- 设置界面重做为 Material Design：卡片分区、圆角控件、底部保存栏、保存状态提示
- 新增署名信息

### 1.0.x
- DeepSeek 问答接入 Aicy 显示与播报
- 多平台余额查询
- 本地音视频播放、模糊搜索、音视频播放器分别选择
- 多轮上下文
- 可选百度在线合成播报（默认关闭）
