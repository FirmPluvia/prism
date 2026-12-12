# 棱镜

**棱镜** 是一款**纯本地零网络**的跨平台个人数字资产与关联图谱端到端加密保险库（基于 Flutter 构建），默认采用干净克制的**简约白**设计语言，全面适配 **Android 边到边沉浸式状态栏 / 导航栏**，并深度参考 FlClash 集成 **`prism_ui` 液态玻璃组件与动态配色系统**（悬浮 `NavigationDock` / 经典停靠 `NavigationBar` 双模式底栏、7 色 HCT 强调色、4 种配色风格、纯黑暗夜、多套切换动效、字号缩放与 3 档液态玻璃质感）。

> 界面中的液态玻璃效果、HCT 动态色彩与交互组件来自开源项目 [`chen08209/prism_ui`](https://github.com/chen08209/prism_ui)（GPL-3.0 协议）。

---

## 核心功能

### 1. 多维数字资产结构化管理 & 纯图标绑定
- **账号与密码**：用户名、邮箱、手机（支持从已有 SIM 卡/资产快速填入）、密码（实时弱密码风险提示）、登录入口、登录方式、实时 TOTP 2FA（支持 Base32 / `otpauth://` URI）、恢复备用码，并内置**会员与扩展参数**（应用/平台名称、区服、第三方授权登录、会员订阅方案、续费日期、设备备注）与快捷自定义参数段。
- **银行卡**：发卡行、持卡人、卡号（Luhn 校验 & 卡组织自动识别）、有效期、CVV、PIN、卡类型（借记卡/信用卡/虚拟卡）、币种、账单/还款日与账单地址。
- **SIM 卡（普通 SIM / eSIM）**：支持切换 **普通 SIM** 与 **eSIM**，记录运营商、号码、国家地区、ICCID，eSIM 模式额外提供 EID、SM-DP+ 地址、激活码/确认码、**LPA 一键解析与合成**、**本地生成 LPA 扫码二维码**、保号规则与「打卡已保号」周期顺延。
- **开发密钥与配置**：专为开发者打造，覆盖 API Key / Token、SSH 私钥、云服务 AK/SK、`.env`、Webhook Secret、TLS 证书、数据库 DSN 与 GPG 密钥，支持运行环境（Production/Staging/Dev/Local）、Access Key ID、多行等宽代码块明文展示与私钥口令独立审计、到期轮换提醒。
- **证件与证书**：支持身份证、护照、驾照及各类职业资格证/学历学位证等，并支持加密图片附件上传与独立打包导出。
- **纯图标头像选择**：在新增/编辑页面直接点击资产图标或右侧应用图标按钮，即可切换选择 **本机已安装应用图标**（Android）或 **24 款内置简约符号图标（支持自定义色彩）**。
- **快捷效率功能**：支持卡片 **一键快捷复制**（密码 / 卡号 / 号码 / 密钥）、按 **最近更新 / 名称 / 关联最多 / 到期优先** 多维排序、**克隆为新资产**，以及自定义敏感字段。

### 2. 资产关联图谱
- 支持为任意两条资产建立带语义方向与备注的关联关系：
  - `绑定手机 / SIM卡`、`绑定银行卡`、`绑定邮箱`、`授权登录方式`、`扣费 / 续费来源`、`安全恢复方式`、`密钥归属 / 用于`、`关联资产`、`自定义关系`
- **全局脉络模式**：力导向 + 碰撞分离防重叠布局，支持自动居中适应与双指缩放/按钮控制。
- **焦点影响分析模式**：同心影响半径视图，任选一张 SIM 卡、银行卡或主力邮箱作为焦点，即刻查看若其变更或过期将影响多少下游账号与开发密钥。

### 3. 本地智能弱密码体检 & 到期提醒
- **纯本地多维启发式密码审计（零联网、不上传任何明文或哈希前缀）**：
  - 常见弱口令与 Leetspeak 变体词典识别（如 `@ -> a`、`0 -> o`、`3 -> e`、`1 -> i/l`）
  - 键盘连续按键轨迹检测（`qwerty`、`1qaz` 等正反方向）
  - 连续递增/递减字母与数字序列（`abcd`、`1234`、`9876`）
  - 重复字符或循环片段（`aaa`、`ababab`）、常见年份与日期（`2026`、`20260520`）
  - **上下文关联检测**：自动比对当前资产的标题、用户名、邮箱、手机号、网址与服务商，避免密码包含个人/账号标识
- **到期与 2FA 工具集**：综合安全评分、未来 30 天 eSIM 保号 & 开发密钥轮换截止提醒、未来 60 天银行卡到期提醒、跨账号重复密码检测、2FA 动态验证码总览与强密码生成器。

---

## 纯本地零网络加密架构

1. **零网络权限 · 纯离线设计**：
   - 完全移除云端同步模块与网络请求依赖（Android 清单不含 `INTERNET` 权限），所有加密运算与安全审计均在本地完成，不向任何服务器发送数据。
2. **零知识端到端加密**：
   - 使用主密码 + 32 字节随机盐 + **PBKDF2-HMAC-SHA256（120,000 次迭代）** 派生 256 位密钥。
   - 使用 **AES-256-GCM**（12 字节随机 Nonce + AAD `prism-vault-v1`）加密整个保险库 JSON，防止篡改。
3. **Android 系统生物识别 + 硬件密钥库 + 防截屏**：
   - 原生接入 `androidx.biometric.BiometricPrompt` 与 **AndroidKeyStore AES-256-GCM 硬件密钥**（支持强生物识别强制每次验证并监听指纹变更失效保护，同时兼容弱生物/锁屏凭据回退）。
   - 默认开启系统级 **`FLAG_SECURE` 防截屏与多任务预览模糊保护**（可在设置中按需开关）。
   - 仅当处于解锁状态时密钥短暂保存在内存中；手动锁定、切后台超时自动清空内存密钥；复制敏感字段默认 30 秒后自动清空剪贴板。
4. **离线加密备份与恢复（`.prism`）**：
   - 在「设置」中支持导出/导入端到端加密的 `.prism` 文件或加密备份文本（含智能合并 / 覆盖模式）。

---

## 本地开发与构建

```bash
# 获取依赖
flutter pub get

# 静态检查与测试
flutter analyze
flutter test

# 构建 Android arm64-v8a Release APK
flutter build apk --release --target-platform android-arm64
```

---

## GitHub Actions 自动构建与发版

仓库内置 [`.github/workflows/build.yml`](.github/workflows/build.yml)：

- **每次推送 `main` / Pull Request / 打 `v*` 标签**：
  - 自动运行 `flutter analyze` 与 `flutter test`
  - 仅构建并上传 **Android `arm64-v8a` APK**（`prism-android-arm64-v8a.apk`），快速轻量
  - 推送 `v*` 标签时自动创建 GitHub Release 并附带 `prism-android-arm64-v8a.apk`
- **按需构建其他平台**：可在 GitHub Actions 手动执行 `Run workflow` 时勾选 `build_other_platforms` 按需构建 Web / Windows / macOS / Linux。

### 可选：配置 Android 正式发布签名

默认未配置签名 Secrets 时会使用 debug 签名构建可直接安装的 Release APK。如需使用自己的正式 Release Keystore，请在 GitHub 仓库 `Settings -> Secrets and variables -> Actions` 添加以下 4 个 Secrets：
- `ANDROID_KEYSTORE_BASE64`：`base64 -w0 your-release.jks` 的输出
- `ANDROID_KEYSTORE_PASSWORD`：Keystore 密码
- `ANDROID_KEY_ALIAS`：Key Alias 名称
- `ANDROID_KEY_PASSWORD`：Key 密码
