package starx.app.prism

import android.Manifest
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Rect
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.util.Base64
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.view.autofill.AutofillManager
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsControllerCompat
import com.google.zxing.BinaryBitmap
import com.google.zxing.MultiFormatReader
import com.google.zxing.RGBLuminanceSource
import com.google.zxing.common.HybridBinarizer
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
        private const val APPS_CHANNEL = "starx.app.prism/installed_apps"
        private const val SECURITY_CHANNEL = "starx.app.prism/security"
        private const val NOTIFICATIONS_CHANNEL = "starx.app.prism/notifications"
        private const val QR_CHANNEL = "starx.app.prism/qr_scanner"
        private const val AUTOFILL_CHANNEL = "starx.app.prism/autofill"
        private const val EXPIRY_CHANNEL_ID = "prism_expiry_reminders"
        private const val REQ_CAPTURE_QR = 9001
        private const val REQ_POST_NOTIFICATIONS = 9002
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
    private var pendingQrResult: MethodChannel.Result? = null
    private var pendingNotificationResult: MethodChannel.Result? = null
    private var privacyShieldView: FrameLayout? = null
    private var privacyShieldCard: GradientDrawable? = null
    private var privacyShieldIcon: ImageView? = null
    private var privacyShieldTitle: TextView? = null
    private var privacyShieldSubtitle: TextView? = null
    private var shieldEnabled = true
    private var shieldIsDark = false
    private var shieldBgColor = Color.parseColor("#F3F5F9")
    private var shieldPrimaryColor = Color.parseColor("#2563EB")

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        val prefs = getSharedPreferences(PREFS_SECURITY, Context.MODE_PRIVATE)
        val preventScreenshots = prefs.getBoolean(KEY_PREVENT_SCREENSHOTS, false)
        applyScreenProtection(preventScreenshots)
        setupPrivacyShieldOverlay()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus && shieldEnabled) {
            showNativePrivacyShield()
        } else if (hasFocus) {
            hideNativePrivacyShield()
        }
    }

    override fun onPause() {
        if (shieldEnabled) {
            showNativePrivacyShield()
        }
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        hideNativePrivacyShield()
    }

    private fun dp(value: Float): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value,
            resources.displayMetrics,
        ).toInt()

    private fun setupPrivacyShieldOverlay() {
        val root = findViewById<ViewGroup>(android.R.id.content) ?: return
        val overlay = FrameLayout(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            )
            visibility = View.GONE
            isClickable = false
            isFocusable = false
        }

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24f), 0, dp(24f), 0)
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER,
            )
        }

        val badgeSize = dp(84f)
        val badgeBg = GradientDrawable().apply {
            cornerRadius = dp(26f).toFloat()
        }
        val iconView = ImageView(this).apply {
            setImageResource(android.R.drawable.ic_lock_lock)
            layoutParams = FrameLayout.LayoutParams(dp(36f), dp(36f), Gravity.CENTER)
        }
        val badgeFrame = FrameLayout(this).apply {
            background = badgeBg
            layoutParams = LinearLayout.LayoutParams(badgeSize, badgeSize).apply {
                bottomMargin = dp(18f)
            }
            addView(iconView)
        }

        val subtitleView = TextView(this).apply {
            text = "隐私保护已开启"
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            isSingleLine = false
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            )
        }

        container.addView(badgeFrame)
        container.addView(subtitleView)
        overlay.addView(container)
        root.addView(overlay)

        privacyShieldView = overlay
        privacyShieldCard = badgeBg
        privacyShieldIcon = iconView
        privacyShieldTitle = null
        privacyShieldSubtitle = subtitleView
        applyPrivacyShieldTheme()
    }

    private fun applyPrivacyShieldTheme() {
        val overlay = privacyShieldView ?: return
        overlay.setBackgroundColor(shieldBgColor)

        val alphaBg = Color.argb(
            32,
            Color.red(shieldPrimaryColor),
            Color.green(shieldPrimaryColor),
            Color.blue(shieldPrimaryColor),
        )
        val alphaStroke = Color.argb(
            72,
            Color.red(shieldPrimaryColor),
            Color.green(shieldPrimaryColor),
            Color.blue(shieldPrimaryColor),
        )
        privacyShieldCard?.apply {
            setColor(alphaBg)
            setStroke(dp(1.2f), alphaStroke)
        }
        privacyShieldIcon?.setColorFilter(shieldPrimaryColor)
        privacyShieldSubtitle?.setTextColor(
            if (shieldIsDark) Color.parseColor("#F1F5F9") else Color.parseColor("#0F172A"),
        )
    }

    private fun showNativePrivacyShield() {
        applyPrivacyShieldTheme()
        WindowInsetsControllerCompat(window, window.decorView).apply {
            isAppearanceLightStatusBars = !shieldIsDark
            isAppearanceLightNavigationBars = !shieldIsDark
        }
        privacyShieldView?.visibility = View.VISIBLE
    }

    private fun hideNativePrivacyShield() {
        privacyShieldView?.visibility = View.GONE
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
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        getSharedPreferences(PREFS_SECURITY, Context.MODE_PRIVATE)
                            .edit()
                            .putBoolean(KEY_PREVENT_SCREENSHOTS, enabled)
                            .apply()
                        applyScreenProtection(enabled)
                        result.success(true)
                    }

                    "setPrivacyShieldConfig" -> {
                        shieldEnabled = call.argument<Boolean>("enabled") ?: true
                        shieldIsDark = call.argument<Boolean>("isDark") ?: false
                        val bgLong = call.argument<Number>("backgroundArgb")?.toLong()
                        val primaryLong = call.argument<Number>("primaryArgb")?.toLong()
                        if (bgLong != null) {
                            shieldBgColor = bgLong.toInt()
                        }
                        if (primaryLong != null) {
                            shieldPrimaryColor = primaryLong.toInt()
                        }
                        applyPrivacyShieldTheme()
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIFICATIONS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS,
                            ) == PackageManager.PERMISSION_GRANTED
                            if (granted) {
                                result.success(true)
                            } else {
                                pendingNotificationResult = result
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    REQ_POST_NOTIFICATIONS,
                                )
                            }
                        } else {
                            result.success(true)
                        }
                    }

                    "showExpiryReminder" -> {
                        val count = call.argument<Number>("count")?.toInt() ?: 0
                        val summary = call.argument<String>("summary") ?: ""
                        result.success(showExpiryReminderNotification(count, summary))
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, QR_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "decodeQrBytes" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        if (bytes == null || bytes.isEmpty()) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        executor.execute {
                            val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                            val decoded = if (bitmap != null) {
                                val text = decodeQrFromBitmap(bitmap)
                                bitmap.recycle()
                                text
                            } else {
                                null
                            }
                            mainHandler.post { result.success(decoded) }
                        }
                    }

                    "captureQr" -> {
                        if (pendingQrResult != null) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
                        if (intent.resolveActivity(packageManager) == null) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        pendingQrResult = result
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, REQ_CAPTURE_QR)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUTOFILL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "syncAccounts" -> {
                        @Suppress("UNCHECKED_CAST")
                        val accounts =
                            call.argument<List<Map<String, Any?>>>("accounts") ?: emptyList()
                        PrismAutofillBridge.syncAccounts(accounts)
                        result.success(true)
                    }

                    "clearAccounts" -> {
                        PrismAutofillBridge.clear()
                        result.success(true)
                    }

                    "isAutofillServiceEnabled" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val afm = getSystemService(AutofillManager::class.java)
                            result.success(afm?.hasEnabledAutofillServices() == true)
                        } else {
                            result.success(false)
                        }
                    }

                    "openAutofillSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val intent = Intent(Settings.ACTION_REQUEST_SET_AUTOFILL_SERVICE).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_CAPTURE_QR) {
            val pending = pendingQrResult
            pendingQrResult = null
            if (pending == null) return
            if (resultCode != Activity.RESULT_OK) {
                pending.success(null)
                return
            }
            @Suppress("DEPRECATION")
            val bitmap = data?.extras?.get("data") as? Bitmap
            if (bitmap == null) {
                pending.success(null)
                return
            }
            executor.execute {
                val decoded = decodeQrFromBitmap(bitmap)
                mainHandler.post { pending.success(decoded) }
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotificationResult?.success(granted)
            pendingNotificationResult = null
        }
    }

    private fun decodeQrFromBitmap(bitmap: Bitmap): String? {
        return try {
            val w = bitmap.width
            val h = bitmap.height
            val pixels = IntArray(w * h)
            bitmap.getPixels(pixels, 0, w, 0, 0, w, h)
            val source = RGBLuminanceSource(w, h, pixels)
            val binary = BinaryBitmap(HybridBinarizer(source))
            MultiFormatReader().decode(binary).text
        } catch (_: Exception) {
            null
        }
    }

    private fun showExpiryReminderNotification(count: Int, summary: String): Boolean {
        if (count <= 0) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
            ) != PackageManager.PERMISSION_GRANTED
        ) {
            return false
        }
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                EXPIRY_CHANNEL_ID,
                "资产到期与保号提醒",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "用于提醒 SIM 卡保号、开发密钥轮换、证件与证书即将到期"
            }
            nm.createNotificationChannel(channel)
        }
        val contentText = if (summary.isNotBlank()) {
            summary
        } else {
            "有 $count 项资产即将到期或需要保号打卡，请及时查看。"
        }
        val notification = NotificationCompat.Builder(this, EXPIRY_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("棱镜 · 到期与保号提醒")
            .setContentText(contentText)
            .setStyle(NotificationCompat.BigTextStyle().bigText(contentText))
            .setAutoCancel(true)
            .build()
        NotificationManagerCompat.from(this).notify(1001, notification)
        return true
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
