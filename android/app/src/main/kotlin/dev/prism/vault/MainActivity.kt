package dev.prism.vault

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Rect
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.util.Base64
import android.view.WindowManager
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.nio.charset.StandardCharsets
import java.security.KeyStore
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val APPS_CHANNEL = "dev.prism.vault/installed_apps"
        private const val SECURITY_CHANNEL = "dev.prism.vault/security"
        private const val ICON_SIZE_PX = 96

        private const val PREFS_SECURITY = "prism_security_prefs"
        private const val KEY_PREVENT_SCREENSHOTS = "prevent_screenshots"

        private const val PREFS_BIOMETRIC = "prism_biometric_store"
        private const val KEY_BIO_MODE = "mode"
        private const val KEY_BIO_IV = "iv"
        private const val KEY_BIO_DATA = "data"

        private const val ANDROID_KEYSTORE = "AndroidKeyStore"
        private const val STRONG_KEY_ALIAS = "prism_bio_strong_key"
        private const val DEVICE_KEY_ALIAS = "prism_bio_device_key"
        private const val AES_GCM_TRANSFORMATION = "AES/GCM/NoPadding"
    }

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        val prefs = getSharedPreferences(PREFS_SECURITY, Context.MODE_PRIVATE)
        val preventScreenshots = prefs.getBoolean(KEY_PREVENT_SCREENSHOTS, true)
        applyScreenProtection(preventScreenshots)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APPS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInstalledApps" -> {
                        executor.execute {
                            val apps = queryInstalledLaunchableApps()
                            mainHandler.post { result.success(apps) }
                        }
                    }

                    "getAppIcon" -> {
                        val packageName = call.argument<String>("packageName")
                        if (packageName.isNullOrBlank()) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        executor.execute {
                            val bytes = loadAppIconPng(packageName)
                            mainHandler.post { result.success(bytes) }
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setScreenProtection" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        getSharedPreferences(PREFS_SECURITY, Context.MODE_PRIVATE)
                            .edit()
                            .putBoolean(KEY_PREVENT_SCREENSHOTS, enabled)
                            .apply()
                        applyScreenProtection(enabled)
                        result.success(true)
                    }

                    "checkBiometricAvailability" -> {
                        result.success(checkBiometricAvailabilityMap())
                    }

                    "hasBiometricSecret" -> {
                        result.success(hasStoredBiometricSecret())
                    }

                    "enableBiometric" -> {
                        val secret = call.argument<String>("secret")
                        val title = call.argument<String>("title") ?: "开启生物识别解锁"
                        val subtitle = call.argument<String>("subtitle") ?: "请验证指纹或面容"
                        if (secret.isNullOrEmpty()) {
                            result.success(
                                mapOf(
                                    "ok" to false,
                                    "cancelled" to false,
                                    "message" to "无法获取当前主密码",
                                ),
                            )
                            return@setMethodCallHandler
                        }
                        handleEnableBiometric(secret, title, subtitle, result)
                    }

                    "authenticateBiometric" -> {
                        val title = call.argument<String>("title") ?: "解锁棱镜保险库"
                        val subtitle = call.argument<String>("subtitle") ?: "使用系统生物识别验证身份"
                        handleAuthenticateBiometric(title, subtitle, result)
                    }

                    "disableBiometric" -> {
                        clearBiometricData()
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        executor.shutdownNow()
        super.onDestroy()
    }

    private fun applyScreenProtection(enabled: Boolean) {
        if (enabled) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    private fun checkBiometricAvailabilityMap(): Map<String, Boolean> {
        val manager = BiometricManager.from(this)
        val strongOk =
            manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG) ==
                BiometricManager.BIOMETRIC_SUCCESS
        val weakOrDeviceOk =
            manager.canAuthenticate(
                BiometricManager.Authenticators.BIOMETRIC_WEAK or
                    BiometricManager.Authenticators.DEVICE_CREDENTIAL,
            ) == BiometricManager.BIOMETRIC_SUCCESS
        return mapOf(
            "available" to (strongOk || weakOrDeviceOk),
            "strongAvailable" to strongOk,
        )
    }

    private fun hasStoredBiometricSecret(): Boolean {
        val prefs = getSharedPreferences(PREFS_BIOMETRIC, Context.MODE_PRIVATE)
        val mode = prefs.getString(KEY_BIO_MODE, null) ?: return false
        val iv = prefs.getString(KEY_BIO_IV, null) ?: return false
        val data = prefs.getString(KEY_BIO_DATA, null) ?: return false
        if (iv.isEmpty() || data.isEmpty()) return false

        val alias = if (mode == "strong") STRONG_KEY_ALIAS else DEVICE_KEY_ALIAS
        return try {
            val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
            ks.containsAlias(alias)
        } catch (_: Exception) {
            false
        }
    }

    private fun clearBiometricData() {
        getSharedPreferences(PREFS_BIOMETRIC, Context.MODE_PRIVATE)
            .edit()
            .clear()
            .apply()
        try {
            val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
            if (ks.containsAlias(STRONG_KEY_ALIAS)) ks.deleteEntry(STRONG_KEY_ALIAS)
            if (ks.containsAlias(DEVICE_KEY_ALIAS)) ks.deleteEntry(DEVICE_KEY_ALIAS)
        } catch (_: Exception) {
        }
    }

    private fun createStrongSecretKey(): SecretKey {
        val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        if (ks.containsAlias(STRONG_KEY_ALIAS)) {
            ks.deleteEntry(STRONG_KEY_ALIAS)
        }
        val keyGenerator =
            KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        val builder = KeyGenParameterSpec.Builder(
            STRONG_KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .setUserAuthenticationRequired(true)
            .setInvalidatedByBiometricEnrollment(true)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            builder.setUserAuthenticationParameters(
                0,
                KeyProperties.AUTH_BIOMETRIC_STRONG,
            )
        } else {
            @Suppress("DEPRECATION")
            builder.setUserAuthenticationValidityDurationSeconds(-1)
        }
        keyGenerator.init(builder.build())
        return keyGenerator.generateKey()
    }

    private fun getOrCreateDeviceSecretKey(): SecretKey {
        val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        val existing = ks.getKey(DEVICE_KEY_ALIAS, null) as? SecretKey
        if (existing != null) return existing

        val keyGenerator =
            KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        val spec = KeyGenParameterSpec.Builder(
            DEVICE_KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .setUserAuthenticationRequired(false)
            .build()
        keyGenerator.init(spec)
        return keyGenerator.generateKey()
    }

    private fun handleEnableBiometric(
        secret: String,
        title: String,
        subtitle: String,
        result: MethodChannel.Result,
    ) {
        val availability = checkBiometricAvailabilityMap()
        if (availability["available"] != true) {
            result.success(
                mapOf(
                    "ok" to false,
                    "cancelled" to false,
                    "message" to "当前设备未录入系统生物识别或锁屏凭据",
                ),
            )
            return
        }

        val replied = AtomicBoolean(false)
        fun replyOnce(payload: Map<String, Any?>) {
            if (replied.compareAndSet(false, true)) {
                mainHandler.post { result.success(payload) }
            }
        }

        val mainExecutor = ContextCompat.getMainExecutor(this)
        val useStrong = availability["strongAvailable"] == true

        if (useStrong) {
            try {
                val key = createStrongSecretKey()
                val cipher = Cipher.getInstance(AES_GCM_TRANSFORMATION)
                cipher.init(Cipher.ENCRYPT_MODE, key)

                val prompt = BiometricPrompt(
                    this,
                    mainExecutor,
                    object : BiometricPrompt.AuthenticationCallback() {
                        override fun onAuthenticationSucceeded(
                            authResult: BiometricPrompt.AuthenticationResult,
                        ) {
                            try {
                                val authedCipher = authResult.cryptoObject?.cipher ?: cipher
                                val encrypted = authedCipher.doFinal(
                                    secret.toByteArray(StandardCharsets.UTF_8),
                                )
                                saveBiometricCiphertext("strong", authedCipher.iv, encrypted)
                                replyOnce(mapOf("ok" to true))
                            } catch (e: Exception) {
                                clearBiometricData()
                                replyOnce(
                                    mapOf(
                                        "ok" to false,
                                        "cancelled" to false,
                                        "message" to "加密保存生物识别凭据失败：${e.message ?: "未知错误"}",
                                    ),
                                )
                            }
                        }

                        override fun onAuthenticationError(
                            errorCode: Int,
                            errString: CharSequence,
                        ) {
                            val cancelled = isCancelError(errorCode)
                            replyOnce(
                                mapOf(
                                    "ok" to false,
                                    "cancelled" to cancelled,
                                    "message" to errString.toString(),
                                ),
                            )
                        }
                    },
                )

                val promptInfo = BiometricPrompt.PromptInfo.Builder()
                    .setTitle(title)
                    .setSubtitle(subtitle)
                    .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
                    .setNegativeButtonText("取消")
                    .build()

                prompt.authenticate(promptInfo, BiometricPrompt.CryptoObject(cipher))
            } catch (e: Exception) {
                replyOnce(
                    mapOf(
                        "ok" to false,
                        "cancelled" to false,
                        "message" to "初始化硬件生物识别密钥失败：${e.message ?: "未知错误"}",
                    ),
                )
            }
            return
        }

        // Fallback mode for BIOMETRIC_WEAK / DEVICE_CREDENTIAL devices
        try {
            val prompt = BiometricPrompt(
                this,
                mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(
                        authResult: BiometricPrompt.AuthenticationResult,
                    ) {
                        try {
                            val key = getOrCreateDeviceSecretKey()
                            val cipher = Cipher.getInstance(AES_GCM_TRANSFORMATION)
                            cipher.init(Cipher.ENCRYPT_MODE, key)
                            val encrypted = cipher.doFinal(
                                secret.toByteArray(StandardCharsets.UTF_8),
                            )
                            saveBiometricCiphertext("device", cipher.iv, encrypted)
                            replyOnce(mapOf("ok" to true))
                        } catch (e: Exception) {
                            clearBiometricData()
                            replyOnce(
                                mapOf(
                                    "ok" to false,
                                    "cancelled" to false,
                                    "message" to "保存生物识别凭据失败：${e.message ?: "未知错误"}",
                                ),
                            )
                        }
                    }

                    override fun onAuthenticationError(
                        errorCode: Int,
                        errString: CharSequence,
                    ) {
                        val cancelled = isCancelError(errorCode)
                        replyOnce(
                            mapOf(
                                "ok" to false,
                                "cancelled" to cancelled,
                                "message" to errString.toString(),
                            ),
                        )
                    }
                },
            )

            val promptInfo = BiometricPrompt.PromptInfo.Builder()
                .setTitle(title)
                .setSubtitle(subtitle)
                .setAllowedAuthenticators(
                    BiometricManager.Authenticators.BIOMETRIC_WEAK or
                        BiometricManager.Authenticators.DEVICE_CREDENTIAL,
                )
                .build()

            prompt.authenticate(promptInfo)
        } catch (e: Exception) {
            replyOnce(
                mapOf(
                    "ok" to false,
                    "cancelled" to false,
                    "message" to "调起系统身份验证失败：${e.message ?: "未知错误"}",
                ),
            )
        }
    }

    private fun handleAuthenticateBiometric(
        title: String,
        subtitle: String,
        result: MethodChannel.Result,
    ) {
        val prefs = getSharedPreferences(PREFS_BIOMETRIC, Context.MODE_PRIVATE)
        val mode = prefs.getString(KEY_BIO_MODE, null)
        val ivB64 = prefs.getString(KEY_BIO_IV, null)
        val dataB64 = prefs.getString(KEY_BIO_DATA, null)
        if (mode == null || ivB64 == null || dataB64 == null) {
            result.success(
                mapOf(
                    "ok" to false,
                    "cancelled" to false,
                    "message" to "尚未开启生物识别解锁",
                ),
            )
            return
        }

        val iv = Base64.decode(ivB64, Base64.NO_WRAP)
        val cipherBytes = Base64.decode(dataB64, Base64.NO_WRAP)

        val replied = AtomicBoolean(false)
        fun replyOnce(payload: Map<String, Any?>) {
            if (replied.compareAndSet(false, true)) {
                mainHandler.post { result.success(payload) }
            }
        }

        val mainExecutor = ContextCompat.getMainExecutor(this)

        if (mode == "strong") {
            try {
                val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
                val key = ks.getKey(STRONG_KEY_ALIAS, null) as? SecretKey
                if (key == null) {
                    clearBiometricData()
                    replyOnce(
                        mapOf(
                            "ok" to false,
                            "invalidated" to true,
                            "message" to "生物识别密钥不存在，请使用主密码解锁后重新开启",
                        ),
                    )
                    return
                }
                val cipher = Cipher.getInstance(AES_GCM_TRANSFORMATION)
                cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, iv))

                val prompt = BiometricPrompt(
                    this,
                    mainExecutor,
                    object : BiometricPrompt.AuthenticationCallback() {
                        override fun onAuthenticationSucceeded(
                            authResult: BiometricPrompt.AuthenticationResult,
                        ) {
                            try {
                                val authedCipher = authResult.cryptoObject?.cipher ?: cipher
                                val plain = authedCipher.doFinal(cipherBytes)
                                replyOnce(
                                    mapOf(
                                        "ok" to true,
                                        "secret" to String(plain, StandardCharsets.UTF_8),
                                    ),
                                )
                            } catch (e: Exception) {
                                replyOnce(
                                    mapOf(
                                        "ok" to false,
                                        "cancelled" to false,
                                        "message" to "解密失败：${e.message ?: "请改用主密码"}",
                                    ),
                                )
                            }
                        }

                        override fun onAuthenticationError(
                            errorCode: Int,
                            errString: CharSequence,
                        ) {
                            replyOnce(
                                mapOf(
                                    "ok" to false,
                                    "cancelled" to isCancelError(errorCode),
                                    "message" to errString.toString(),
                                ),
                            )
                        }
                    },
                )

                val promptInfo = BiometricPrompt.PromptInfo.Builder()
                    .setTitle(title)
                    .setSubtitle(subtitle)
                    .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
                    .setNegativeButtonText("使用主密码")
                    .build()

                prompt.authenticate(promptInfo, BiometricPrompt.CryptoObject(cipher))
            } catch (_: KeyPermanentlyInvalidatedException) {
                clearBiometricData()
                replyOnce(
                    mapOf(
                        "ok" to false,
                        "invalidated" to true,
                        "message" to "检测到系统生物特征已变更，请先使用主密码解锁并重新开启生物识别",
                    ),
                )
            } catch (e: Exception) {
                replyOnce(
                    mapOf(
                        "ok" to false,
                        "cancelled" to false,
                        "message" to "生物识别不可用：${e.message ?: "请改用主密码"}",
                    ),
                )
            }
            return
        }

        // Device/weak mode
        try {
            val prompt = BiometricPrompt(
                this,
                mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(
                        authResult: BiometricPrompt.AuthenticationResult,
                    ) {
                        try {
                            val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
                            val key = ks.getKey(DEVICE_KEY_ALIAS, null) as? SecretKey
                            if (key == null) {
                                clearBiometricData()
                                replyOnce(
                                    mapOf(
                                        "ok" to false,
                                        "invalidated" to true,
                                        "message" to "密钥已失效，请改用主密码解锁",
                                    ),
                                )
                                return
                            }
                            val cipher = Cipher.getInstance(AES_GCM_TRANSFORMATION)
                            cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, iv))
                            val plain = cipher.doFinal(cipherBytes)
                            replyOnce(
                                mapOf(
                                    "ok" to true,
                                    "secret" to String(plain, StandardCharsets.UTF_8),
                                ),
                            )
                        } catch (e: Exception) {
                            replyOnce(
                                mapOf(
                                    "ok" to false,
                                    "cancelled" to false,
                                    "message" to "验证后解密失败：${e.message ?: "请改用主密码"}",
                                ),
                            )
                        }
                    }

                    override fun onAuthenticationError(
                        errorCode: Int,
                        errString: CharSequence,
                    ) {
                        replyOnce(
                            mapOf(
                                "ok" to false,
                                "cancelled" to isCancelError(errorCode),
                                "message" to errString.toString(),
                            ),
                        )
                    }
                },
            )

            val promptInfo = BiometricPrompt.PromptInfo.Builder()
                .setTitle(title)
                .setSubtitle(subtitle)
                .setAllowedAuthenticators(
                    BiometricManager.Authenticators.BIOMETRIC_WEAK or
                        BiometricManager.Authenticators.DEVICE_CREDENTIAL,
                )
                .build()

            prompt.authenticate(promptInfo)
        } catch (e: Exception) {
            replyOnce(
                mapOf(
                    "ok" to false,
                    "cancelled" to false,
                    "message" to "系统身份验证调起失败：${e.message ?: "请改用主密码"}",
                ),
            )
        }
    }

    private fun saveBiometricCiphertext(mode: String, iv: ByteArray, data: ByteArray) {
        getSharedPreferences(PREFS_BIOMETRIC, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_BIO_MODE, mode)
            .putString(KEY_BIO_IV, Base64.encodeToString(iv, Base64.NO_WRAP))
            .putString(KEY_BIO_DATA, Base64.encodeToString(data, Base64.NO_WRAP))
            .apply()
    }

    private fun isCancelError(errorCode: Int): Boolean {
        return errorCode == BiometricPrompt.ERROR_USER_CANCELED ||
            errorCode == BiometricPrompt.ERROR_NEGATIVE_BUTTON ||
            errorCode == BiometricPrompt.ERROR_CANCELED
    }

    private fun queryInstalledLaunchableApps(): List<Map<String, String>> {
        return try {
            val pm = applicationContext.packageManager
            val intent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_LAUNCHER)
            }
            val resolveInfos: List<ResolveInfo> =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.queryIntentActivities(
                        intent,
                        PackageManager.ResolveInfoFlags.of(0L),
                    )
                } else {
                    @Suppress("DEPRECATION")
                    pm.queryIntentActivities(intent, 0)
                }

            val seen = HashSet<String>()
            val items = ArrayList<Map<String, String>>()
            val selfPkg = applicationContext.packageName

            for (info in resolveInfos) {
                val activityInfo = info.activityInfo ?: continue
                val pkg = activityInfo.packageName ?: continue
                if (pkg == selfPkg || !seen.add(pkg)) continue

                val label = info.loadLabel(pm)?.toString()?.trim()
                val appName = if (!label.isNullOrEmpty()) label else pkg
                items.add(
                    mapOf(
                        "packageName" to pkg,
                        "appName" to appName,
                    ),
                )
            }

            items.sortWith(compareBy(String.CASE_INSENSITIVE_ORDER) { it["appName"] ?: "" })
            items
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun loadAppIconPng(packageName: String): ByteArray? {
        return try {
            val pm = applicationContext.packageManager
            val drawable = pm.getApplicationIcon(packageName)
            drawableToPng(drawable)
        } catch (_: Exception) {
            null
        }
    }

    private fun drawableToPng(drawable: Drawable): ByteArray {
        val bitmap = Bitmap.createBitmap(
            ICON_SIZE_PX,
            ICON_SIZE_PX,
            Bitmap.Config.ARGB_8888,
        )
        val canvas = Canvas(bitmap)
        val previousBounds = Rect(drawable.bounds)
        drawable.setBounds(0, 0, ICON_SIZE_PX, ICON_SIZE_PX)
        drawable.draw(canvas)
        drawable.bounds = previousBounds

        val output = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, output)
        bitmap.recycle()
        return output.toByteArray()
    }
}
