package starx.app.prism

import android.app.Activity
import android.app.assist.AssistStructure
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.text.InputType
import android.util.Base64
import android.view.Gravity
import android.view.View
import android.view.autofill.AutofillManager
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
import androidx.annotation.RequiresApi
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import org.json.JSONObject
import java.nio.charset.StandardCharsets
import java.security.KeyStore
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

@RequiresApi(Build.VERSION_CODES.O)
class AutofillAuthActivity : FragmentActivity() {

    companion object {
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

    private lateinit var statusText: TextView
    private lateinit var passwordInput: EditText
    private lateinit var unlockButton: Button
    private lateinit var bioButton: Button

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(56, 48, 56, 40)
            background = GradientDrawable().apply {
                setColor(Color.WHITE)
                cornerRadius = 40f
            }
        }

        val titleView = TextView(this).apply {
            text = "解锁棱镜自动填充"
            textSize = 18f
            setTextColor(Color.parseColor("#0F172A"))
            setPadding(0, 0, 0, 8)
        }
        root.addView(titleView)

        statusText = TextView(this).apply {
            text = "输入主密码或使用生物识别验证后填充"
            textSize = 13f
            setTextColor(Color.parseColor("#64748B"))
            setPadding(0, 0, 0, 28)
        }
        root.addView(statusText)

        passwordInput = EditText(this).apply {
            hint = "主密码"
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            setSingleLine(true)
        }
        root.addView(passwordInput)

        val btnRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.END
            setPadding(0, 28, 0, 0)
        }

        val hasBio = hasBiometricSecret()
        bioButton = Button(this).apply {
            text = "生物识别"
            visibility = if (hasBio) View.VISIBLE else View.GONE
            setOnClickListener { triggerBiometricPrompt() }
        }
        btnRow.addView(bioButton)

        val cancelBtn = Button(this).apply {
            text = "取消"
            setOnClickListener {
                setResult(Activity.RESULT_CANCELED)
                finish()
            }
        }
        btnRow.addView(cancelBtn)

        unlockButton = Button(this).apply {
            text = "解锁并填充"
            setOnClickListener {
                val pwd = passwordInput.text.toString()
                if (pwd.isEmpty()) {
                    statusText.text = "请输入主密码"
                    statusText.setTextColor(Color.parseColor("#DC2626"))
                    return@setOnClickListener
                }
                unlockWithMasterPassword(pwd)
            }
        }
        btnRow.addView(unlockButton)

        root.addView(btnRow)
        setContentView(root)

        if (hasBio) {
            mainHandler.post { triggerBiometricPrompt() }
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        executor.shutdownNow()
    }

    private fun hasBiometricSecret(): Boolean {
        val prefs = getSharedPreferences(PREFS_BIOMETRIC, Context.MODE_PRIVATE)
        val mode = prefs.getString(KEY_BIO_MODE, null)
        val iv = prefs.getString(KEY_BIO_IV, null)
        val data = prefs.getString(KEY_BIO_DATA, null)
        return mode != null && iv != null && data != null
    }

    private fun triggerBiometricPrompt() {
        val prefs = getSharedPreferences(PREFS_BIOMETRIC, Context.MODE_PRIVATE)
        val mode = prefs.getString(KEY_BIO_MODE, null) ?: return
        val ivB64 = prefs.getString(KEY_BIO_IV, null) ?: return
        val dataB64 = prefs.getString(KEY_BIO_DATA, null) ?: return

        val iv = Base64.decode(ivB64, Base64.NO_WRAP)
        val cipherBytes = Base64.decode(dataB64, Base64.NO_WRAP)
        val mainExecutor = ContextCompat.getMainExecutor(this)

        if (mode == "strong") {
            try {
                val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
                val key = ks.getKey(STRONG_KEY_ALIAS, null) as? SecretKey ?: return
                val cipher = Cipher.getInstance(AES_GCM_TRANSFORMATION)
                cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, iv))

                val prompt = BiometricPrompt(
                    this,
                    mainExecutor,
                    object : BiometricPrompt.AuthenticationCallback() {
                        override fun onAuthenticationSucceeded(
                            result: BiometricPrompt.AuthenticationResult,
                        ) {
                            try {
                                val outCipher = result.cryptoObject?.cipher ?: return
                                val plain = outCipher.doFinal(cipherBytes)
                                val secret = String(plain, StandardCharsets.UTF_8)
                                unlockWithMasterPassword(secret)
                            } catch (e: Exception) {
                                statusText.text = "生物识别解封失败，请使用主密码"
                                statusText.setTextColor(Color.parseColor("#DC2626"))
                            }
                        }

                        override fun onAuthenticationError(
                            errorCode: Int,
                            errString: CharSequence,
                        ) {
                            statusText.text = "请使用主密码解锁"
                        }
                    },
                )

                val info = BiometricPrompt.PromptInfo.Builder()
                    .setTitle("解锁棱镜自动填充")
                    .setSubtitle("验证指纹或面容后立即填充密码")
                    .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
                    .setNegativeButtonText("改用主密码")
                    .build()
                prompt.authenticate(info, BiometricPrompt.CryptoObject(cipher))
            } catch (_: Exception) {
                statusText.text = "请使用主密码解锁"
            }
        } else {
            val prompt = BiometricPrompt(
                this,
                mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(
                        result: BiometricPrompt.AuthenticationResult,
                    ) {
                        try {
                            val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
                            val key = ks.getKey(DEVICE_KEY_ALIAS, null) as? SecretKey ?: return
                            val cipher = Cipher.getInstance(AES_GCM_TRANSFORMATION)
                            cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, iv))
                            val plain = cipher.doFinal(cipherBytes)
                            val secret = String(plain, StandardCharsets.UTF_8)
                            unlockWithMasterPassword(secret)
                        } catch (_: Exception) {
                            statusText.text = "设备凭据解封失败，请使用主密码"
                            statusText.setTextColor(Color.parseColor("#DC2626"))
                        }
                    }

                    override fun onAuthenticationError(
                        errorCode: Int,
                        errString: CharSequence,
                    ) {
                        statusText.text = "请使用主密码解锁"
                    }
                },
            )

            val info = BiometricPrompt.PromptInfo.Builder()
                .setTitle("解锁棱镜自动填充")
                .setSubtitle("验证身份后立即填充密码")
                .setAllowedAuthenticators(
                    BiometricManager.Authenticators.BIOMETRIC_STRONG or
                        BiometricManager.Authenticators.DEVICE_CREDENTIAL,
                )
                .build()
            prompt.authenticate(info)
        }
    }

    private fun unlockWithMasterPassword(masterPassword: String) {
        unlockButton.isEnabled = false
        bioButton.isEnabled = false
        statusText.text = "正在解密保险库..."
        statusText.setTextColor(Color.parseColor("#475569"))

        executor.execute {
            try {
                val file = PrismAutofillBridge.vaultFile(this)
                if (!file.exists()) {
                    throw IllegalStateException("未找到本地保险库文件")
                }

                val envelope = JSONObject(file.readText(StandardCharsets.UTF_8))
                val kdf = envelope.getJSONObject("kdf")
                val cipherObj = envelope.getJSONObject("cipher")

                val iterations = kdf.getInt("iterations")
                val salt = Base64.decode(kdf.getString("salt"), Base64.DEFAULT)
                val nonce = Base64.decode(cipherObj.getString("nonce"), Base64.DEFAULT)
                val mac = Base64.decode(cipherObj.getString("mac"), Base64.DEFAULT)
                val cipherBytes = Base64.decode(cipherObj.getString("ciphertext"), Base64.DEFAULT)

                val spec = PBEKeySpec(masterPassword.toCharArray(), salt, iterations, 256)
                val factory = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                val keyBytes = factory.generateSecret(spec).encoded
                val secretKey = SecretKeySpec(keyBytes, "AES")

                val gcmCipher = Cipher.getInstance("AES/GCM/NoPadding")
                gcmCipher.init(Cipher.DECRYPT_MODE, secretKey, GCMParameterSpec(128, nonce))
                gcmCipher.updateAAD("prism-vault-v1".toByteArray(StandardCharsets.UTF_8))
                val plainBytes = gcmCipher.doFinal(cipherBytes + mac)

                val doc = JSONObject(String(plainBytes, StandardCharsets.UTF_8))
                val items = doc.optJSONArray("items")
                val accounts = mutableListOf<AutofillAccountEntry>()
                if (items != null) {
                    for (i in 0 until items.length()) {
                        val item = items.optJSONObject(i) ?: continue
                        if (item.optBoolean("deleted", false)) continue
                        if (item.optString("category") != "account") continue

                        val details = item.optJSONObject("details") ?: JSONObject()
                        val username = details.optString("username", "")
                        val email = details.optString("email", "")
                        val password = details.optString("password", "")
                        if (username.isEmpty() && email.isEmpty() && password.isEmpty()) continue

                        accounts.add(
                            AutofillAccountEntry(
                                id = item.optString("id", ""),
                                title = item.optString("title", ""),
                                username = username,
                                email = email,
                                password = password,
                                website = details.optString("website", ""),
                                appName = details.optString("appName", ""),
                            ),
                        )
                    }
                }

                PrismAutofillBridge.syncEntries(accounts)

                val structure: AssistStructure? =
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        intent.getParcelableExtra(
                            AutofillManager.EXTRA_ASSIST_STRUCTURE,
                            AssistStructure::class.java,
                        )
                    } else {
                        @Suppress("DEPRECATION")
                        intent.getParcelableExtra(AutofillManager.EXTRA_ASSIST_STRUCTURE)
                    }

                val fillResponse = if (structure != null) {
                    val parsed = PrismAutofillService.parseStructure(structure)
                    PrismAutofillService.buildFillResponse(
                        packageName,
                        structure,
                        parsed,
                        accounts,
                    )
                } else {
                    null
                }

                mainHandler.post {
                    val replyIntent = Intent()
                    if (fillResponse != null) {
                        replyIntent.putExtra(
                            AutofillManager.EXTRA_AUTHENTICATION_RESULT,
                            fillResponse,
                        )
                    }
                    setResult(Activity.RESULT_OK, replyIntent)
                    finish()
                }
            } catch (_: Exception) {
                mainHandler.post {
                    unlockButton.isEnabled = true
                    bioButton.isEnabled = true
                    statusText.text = "主密码错误或解密失败，请重试"
                    statusText.setTextColor(Color.parseColor("#DC2626"))
                }
            }
        }
    }
}
