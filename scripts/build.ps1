$ErrorActionPreference = "Continue"
if (Get-Variable -Name PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue) {
    $PSNativeCommandUseErrorActionPreference = $false
}

$RepoUrl = "https://github.com/FirmPluvia/prism.git"
$RepoDirName = "prism"

function Write-Info($Msg) { Write-Host "[INFO] $Msg" -ForegroundColor Cyan }
function Write-Ok($Msg)   { Write-Host "[OK]   $Msg" -ForegroundColor Green }
function Write-Warn($Msg) { Write-Host "[WARN] $Msg" -ForegroundColor Yellow }
function Write-Err($Msg)  { Write-Host "[ERR]  $Msg" -ForegroundColor Red }

function Assert-Cmd($Cmd, $Hint) {
    if (-not (Get-Command $Cmd -ErrorAction SilentlyContinue)) {
        throw "未检测到 $Cmd。$Hint"
    }
}

function Invoke-Checked {
    param([scriptblock]$Command, [string]$ErrMsg)
    & $Command
    if ($LASTEXITCODE -ne 0) {
        throw "$ErrMsg (退出码: $LASTEXITCODE)"
    }
}

try {
    Write-Host "=========================================="
    Write-Host "   棱镜 (Prism) Windows 本地构建脚本"
    Write-Host "=========================================="

    # 1. 自动检测环境
    Write-Info "正在检测基础构建环境..."
    Assert-Cmd "git" "请先安装 Git: https://git-scm.com/"
    Assert-Cmd "flutter" "请先安装 Flutter SDK (stable) 并添加到 PATH: https://docs.flutter.dev/get-started/install"

    $GitVer = (& git --version 2>&1 | Out-String).Trim()
    Write-Ok ("Git: " + $GitVer)
    $FlutterVer = (& flutter --version 2>$null | Select-Object -First 1)
    if (-not $FlutterVer) { $FlutterVer = "已检测到 flutter" }
    Write-Ok ("Flutter: " + $FlutterVer)

    # 2. 拉取最新版源码
    $InRepo = (Test-Path "pubspec.yaml") -and ((Get-Content "pubspec.yaml" -Raw -Encoding UTF8) -match "(?m)^name:\s*prism\s*$")
    if ($InRepo) {
        Write-Info "检测到当前已在 prism 仓库目录，正在拉取最新源码..."
        $Dirty = (& git status --porcelain 2>&1 | Out-String).Trim()
        if ($Dirty) {
            Write-Warn "检测到本地存在未提交修改，跳过自动 git pull。"
        } else {
            Invoke-Checked { git fetch origin main --tags } "git fetch 失败"
            Invoke-Checked { git pull --ff-only origin main } "git pull 失败"
            $HeadSha = (& git rev-parse --short HEAD).Trim()
            Write-Ok ("已更新到最新 main 分支 (" + $HeadSha + ")")
        }
    } elseif (Test-Path "$RepoDirName\.git") {
        Write-Info "检测到 .\$RepoDirName 目录，正在拉取最新源码..."
        Set-Location $RepoDirName
        $Dirty = (& git status --porcelain 2>&1 | Out-String).Trim()
        if ($Dirty) {
            Write-Warn "目录 $RepoDirName 存在未提交修改，跳过自动 git pull。"
        } else {
            Invoke-Checked { git fetch origin main --tags } "git fetch 失败"
            Invoke-Checked { git pull --ff-only origin main } "git pull 失败"
            $HeadSha = (& git rev-parse --short HEAD).Trim()
            Write-Ok ("已更新到最新 main 分支 (" + $HeadSha + ")")
        }
    } else {
        Write-Info "正在克隆最新源码 ($RepoUrl)..."
        Invoke-Checked { git clone $RepoUrl $RepoDirName } "git clone 失败"
        Set-Location $RepoDirName
        $HeadSha = (& git rev-parse --short HEAD).Trim()
        Write-Ok ("克隆完成 (" + $HeadSha + ")")
    }

    # 3. 下载依赖
    Write-Info "正在下载 Flutter 依赖 (flutter pub get)..."
    Invoke-Checked { flutter pub get } "flutter pub get 失败"
    Write-Ok "依赖下载完成"

    # 4. 提问构建版本与目标平台
    Write-Host ""
    Write-Host "请选择要构建的目标平台："
    Write-Host "  1) Android APK (arm64-v8a) [默认]"
    Write-Host "  2) Windows x64"
    Write-Host "  3) Web"
    $PlatformChoice = Read-Host "输入编号 [1-3] (默认 1)"
    if ([string]::IsNullOrWhiteSpace($PlatformChoice)) { $PlatformChoice = "1" }

    Write-Host ""
    Write-Host "请选择构建模式："
    Write-Host "  1) Release (正式发布版) [默认]"
    Write-Host "  2) Profile (性能分析版)"
    Write-Host "  3) Debug   (调试版)"
    $ModeChoice = Read-Host "输入编号 [1-3] (默认 1)"
    if ([string]::IsNullOrWhiteSpace($ModeChoice)) { $ModeChoice = "1" }

    switch ($ModeChoice) {
        "1" { $BuildMode = "release"; $ModeFlag = "--release"; $ModeTitle = "Release" }
        "2" { $BuildMode = "profile"; $ModeFlag = "--profile"; $ModeTitle = "Profile" }
        "3" { $BuildMode = "debug";   $ModeFlag = "--debug";   $ModeTitle = "Debug" }
        default { throw "无效的构建模式选项: $ModeChoice" }
    }

    $PubspecLine = (Select-String -Path "pubspec.yaml" -Pattern "^version:\s*(.+)$").Matches[0].Groups[1].Value.Trim()
    Write-Host ""
    $CustomVersion = Read-Host "请输入自定义版本号 (格式如 1.0.1+2，直接回车使用默认 $PubspecLine)"

    $VersionArgs = @()
    if (-not [string]::IsNullOrWhiteSpace($CustomVersion)) {
        if ($CustomVersion -match "^([^+]+)\+(\d+)$") {
            $VersionArgs += "--build-name=$($Matches[1])"
            $VersionArgs += "--build-number=$($Matches[2])"
        } else {
            $VersionArgs += "--build-name=$CustomVersion"
        }
        $TagVer = $CustomVersion
    } else {
        $TagVer = $PubspecLine
    }

    Write-Host ""
    $RunChecks = Read-Host "是否在构建前运行静态分析与测试 (flutter analyze && flutter test)? [y/N]"
    if ($RunChecks -match "^[yY]$") {
        Write-Info "正在运行 flutter analyze..."
        Invoke-Checked { flutter analyze } "flutter analyze 未通过"
        Write-Info "正在运行 flutter test..."
        Invoke-Checked { flutter test } "flutter test 未通过"
        Write-Ok "静态分析与测试全部通过"
    }

    # 5. 执行构建输出
    New-Item -ItemType Directory -Force -Path "dist" | Out-Null

    switch ($PlatformChoice) {
        "1" {
            Write-Info "正在检测 Android 构建环境..."
            Assert-Cmd "java" "构建 Android APK 需要 JDK 21。"
            if (-not $env:ANDROID_HOME -and -not $env:ANDROID_SDK_ROOT) {
                Write-Warn "未检测到 ANDROID_HOME / ANDROID_SDK_ROOT，若构建失败请检查 Android SDK 配置。"
            }
            if ((Test-Path "android\key.properties") -and (Test-Path "android\app\release-keystore.jks")) {
                Write-Ok "检测到正式签名配置 android\key.properties"
            } else {
                Write-Warn "未检测到正式签名配置，将自动回退使用 debug 签名。"
            }

            Write-Info "开始构建 Android arm64-v8a ($BuildMode)..."
            Invoke-Checked { flutter build apk $ModeFlag --target-platform android-arm64 --no-pub @VersionArgs } "Android APK 构建失败"

            $SrcApk = "build\app\outputs\flutter-apk\app-$BuildMode.apk"
            $OutDir = "dist\android"
            New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
            $OutFile = Join-Path $OutDir "prism-$TagVer-android-arm64-v8a-$BuildMode.apk"
            Copy-Item -Force $SrcApk $OutFile
            Write-Ok ("构建成功！输出文件：" + (Resolve-Path $OutFile))
            Get-Item $OutFile | Select-Object Name, Length
        }
        "2" {
            Write-Info "开始构建 Windows x64 ($BuildMode)..."
            Invoke-Checked { flutter build windows $ModeFlag --no-pub @VersionArgs } "Windows 构建失败"
            $OutDir = "dist\windows\prism-$TagVer-windows-$BuildMode"
            New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
            Copy-Item -Recurse -Force "build\windows\x64\runner\$ModeTitle\*" $OutDir
            Write-Ok ("构建成功！输出目录：" + (Resolve-Path $OutDir))
        }
        "3" {
            Write-Info "开始构建 Web ($BuildMode)..."
            Invoke-Checked { flutter build web $ModeFlag --no-pub @VersionArgs } "Web 构建失败"
            $OutDir = "dist\web\prism-$TagVer-web"
            New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
            Copy-Item -Recurse -Force "build\web\*" $OutDir
            Write-Ok ("构建成功！输出目录：" + (Resolve-Path $OutDir))
        }
        default {
            throw "无效的平台选项: $PlatformChoice"
        }
    }
}
catch {
    Write-Host ""
    Write-Err $_.Exception.Message
}
finally {
    Write-Host ""
    Read-Host "按回车键退出"
}
