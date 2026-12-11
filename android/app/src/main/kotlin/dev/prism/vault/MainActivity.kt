package dev.prism.vault

import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Rect
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "dev.prism.vault/installed_apps"
        private const val ICON_SIZE_PX = 96
    }

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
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
    }

    override fun onDestroy() {
        executor.shutdownNow()
        super.onDestroy()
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
