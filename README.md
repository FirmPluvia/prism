# 棱镜 (Prism)

**棱镜 (Prism)** 是一款跨平台个人数字资产与关联图谱端到端加密保险库（基于 Flutter 构建），默认采用干净克制的**简约白**设计语言，专为管理分散在多个平台上的敏感数字资产而设计：不仅记录账号密码，还完整覆盖 **银行卡、虚拟 eSIM（含 LPA 二维码与保号提醒）、本机应用图标绑定、以及资产之间的双向关联脉络**。

---

## 核心功能

### 1. 五大数字资产结构化管理 & 本机应用图标选择
- **账号与密码**：用户名、邮箱、手机、密码、登录入口、登录方式、实时 TOTP 2FA（支持 Base32 / `otpauth://` URI）与恢复备用码。
- **银行卡**：发卡行、持卡人、卡号（Luhn 校验 & 卡组织自动识别）、有效期、CVV、PIN、卡类型（借记卡/信用卡/虚拟卡）、币种、账单/还款日与账单地址。
- **虚拟 eSIM**：运营商、号码、国家地区、ICCID、EID、SM-DP+ 地址、激活码/确认码、**LPA 一键解析与合成**、**本地生成 LPA 扫码二维码**、保号规则与「打卡已保号」周期顺延。
- **应用与服务**：应用/平台、区服、注册邮箱/手机、第三方授权登录方式（如 Google/Apple 登录）、订阅方案、续费日期与设备备注。
- **读取本机应用图标**：在 Android 设备新增或编辑资产时，可直接读取设备已安装应用列表与图标作为资产头像（并随加密库同步）。
- **自定义资产 & 自定义字段**：每条记录均支持无限扩展自定义键值对，并可独立标记是否敏感遮罩。

### 2. 资产关联图谱（Nexus Graph）
- 支持为任意两条资产建立带语义方向与备注的关联关系：
  - `绑定手机 / eSIM`、`绑定银行卡`、`绑定邮箱`、`授权登录方式`、`扣费 / 续费来源`、`安全恢复方式`、`关联资产`、`自定义关系`
- **全局脉络模式**：力导向 + 碰撞分离防重叠布局，支持自动居中适应与双指缩放/按钮控制。
- **焦点影响分析模式**：同心影响半径视图，任选一张 eSIM、银行卡或主力邮箱作为焦点，即刻查看若其变更或过期将影响多少下游账号与服务。

### 3. 安全工具与到期体检
- 综合安全评分、未来 30 天 eSIM 保号截止提醒、未来 60 天银行卡到期提醒。
- 弱密码与跨账号重复密码检测。
- 2FA 动态验证码总览（每秒倒计时刷新 + 一键复制）。
- 密码强度分析与加密安全随机数密码生成器。

---

## 安全与同步架构

1. **零知识端到端加密**：
   - 使用主密码 + 32 字节随机盐 + **PBKDF2-HMAC-SHA256（120,000 次迭代）** 派生 256 位密钥。
   - 使用 **AES-256-GCM**（12 字节随机 Nonce + AAD `prism-vault-v1`）加密整个保险库 JSON，防止篡改。
   - 仅当处于解锁状态时密钥短暂保存在内存中；手动锁定、切后台超时自动清空内存密钥；复制敏感字段默认 30 秒后自动清空剪贴板。
2. **可选 WebDAV 多端加密同步（默认关闭）**：
   - 默认纯本地加密存储；在「设置」中点击开启 WebDAV 开关后才会展开配置（支持坚果云 / Nextcloud / Alist / 自定义）。
   - 遵循标准 RFC 4918 WebDAV（`PROPFIND` / `MKCOL` / `GET` / `PUT`），采用 **基于时间戳（LWW）+ 墓碑删除（Tombstone）的双向合并**。
   - 同时支持导出/导入离线加密 `.prism` 文件与加密文本备份。

> **坚果云配置提示**：服务器地址填写 `https://dav.jianguoyun.com/dav/`，密码请前往坚果云网页端「账户信息 -> 安全选项 -> 第三方应用管理」生成专用应用密码。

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
