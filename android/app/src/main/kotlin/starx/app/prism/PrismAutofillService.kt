package starx.app.prism

import android.app.PendingIntent
import android.app.assist.AssistStructure
import android.content.Intent
import android.os.Build
import android.os.CancellationSignal
import android.service.autofill.AutofillService
import android.service.autofill.Dataset
import android.service.autofill.FillCallback
import android.service.autofill.FillRequest
import android.service.autofill.FillResponse
import android.service.autofill.SaveCallback
import android.service.autofill.SaveRequest
import android.text.InputType
import android.view.View
import android.view.autofill.AutofillId
import android.view.autofill.AutofillValue
import android.widget.RemoteViews
import androidx.annotation.RequiresApi

@RequiresApi(Build.VERSION_CODES.O)
class PrismAutofillService : AutofillService() {

    data class ParsedFields(
        val usernameIds: MutableList<AutofillId> = mutableListOf(),
        val passwordIds: MutableList<AutofillId> = mutableListOf(),
        val webDomains: MutableList<String> = mutableListOf(),
    )

    override fun onFillRequest(
        request: FillRequest,
        cancellationSignal: CancellationSignal,
        callback: FillCallback,
    ) {
        val contexts = request.fillContexts
        if (contexts.isEmpty()) {
            callback.onSuccess(null)
            return
        }

        val structure = contexts.last().structure
        val parsed = parseStructure(structure)
        if (parsed.usernameIds.isEmpty() && parsed.passwordIds.isEmpty()) {
            callback.onSuccess(null)
            return
        }

        val accounts = PrismAutofillBridge.snapshot()
        if (accounts.isEmpty()) {
            if (!PrismAutofillBridge.vaultFile(this).exists()) {
                callback.onSuccess(null)
                return
            }

            val allIds = (parsed.usernameIds + parsed.passwordIds).toTypedArray()
            val authIntent = Intent(this, AutofillAuthActivity::class.java)
            val flags = PendingIntent.FLAG_CANCEL_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    PendingIntent.FLAG_MUTABLE
                } else {
                    0
                }
            val sender = PendingIntent.getActivity(
                this,
                (System.currentTimeMillis() and 0x7FFFFFFF).toInt(),
                authIntent,
                flags,
            ).intentSender

            val presentation = RemoteViews(
                packageName,
                android.R.layout.simple_list_item_2,
            ).apply {
                setTextViewText(android.R.id.text1, "棱镜保险库已锁定")
                setTextViewText(android.R.id.text2, "轻触验证指纹、面容或主密码后自动填充")
            }

            val authResponse = FillResponse.Builder()
                .setAuthentication(allIds, sender, presentation)
                .build()
            callback.onSuccess(authResponse)
            return
        }

        val response = buildFillResponse(packageName, structure, parsed, accounts)
        callback.onSuccess(response)
    }

    override fun onSaveRequest(request: SaveRequest, callback: SaveCallback) {
        callback.onSuccess()
    }

    companion object {
        fun parseStructure(structure: AssistStructure): ParsedFields {
            val parsed = ParsedFields()
            val windowCount = structure.windowNodeCount
            for (i in 0 until windowCount) {
                traverseNode(structure.getWindowNodeAt(i).rootViewNode, parsed, 0)
            }
            return parsed
        }

        fun buildFillResponse(
            hostPackageName: String,
            structure: AssistStructure,
            parsed: ParsedFields,
            accounts: List<AutofillAccountEntry>,
        ): FillResponse? {
            if (parsed.usernameIds.isEmpty() && parsed.passwordIds.isEmpty()) {
                return null
            }
            val pkgName = structure.activityComponent?.packageName?.lowercase() ?: ""
            val ranked = rankAccounts(accounts, pkgName, parsed.webDomains)
            if (ranked.isEmpty()) return null

            val responseBuilder = FillResponse.Builder()
            var added = 0
            for (acc in ranked.take(12)) {
                val presentation = RemoteViews(
                    hostPackageName,
                    android.R.layout.simple_list_item_2,
                ).apply {
                    setTextViewText(
                        android.R.id.text1,
                        acc.title.ifEmpty { acc.primaryIdentifier },
                    )
                    setTextViewText(
                        android.R.id.text2,
                        "棱镜 · ${acc.primaryIdentifier}",
                    )
                }

                val datasetBuilder = Dataset.Builder(presentation)
                var hasValue = false

                if (acc.primaryIdentifier.isNotEmpty()) {
                    for (id in parsed.usernameIds) {
                        datasetBuilder.setValue(
                            id,
                            AutofillValue.forText(acc.primaryIdentifier),
                        )
                        hasValue = true
                    }
                }
                if (acc.password.isNotEmpty()) {
                    for (id in parsed.passwordIds) {
                        datasetBuilder.setValue(
                            id,
                            AutofillValue.forText(acc.password),
                        )
                        hasValue = true
                    }
                }

                if (hasValue) {
                    responseBuilder.addDataset(datasetBuilder.build())
                    added++
                }
            }
            return if (added > 0) responseBuilder.build() else null
        }

        private fun traverseNode(
            node: AssistStructure.ViewNode?,
            out: ParsedFields,
            depth: Int,
        ) {
            if (node == null || depth > 28) return
            val domain = node.webDomain
            if (!domain.isNullOrBlank()) {
                out.webDomains.add(domain.lowercase())
            }

            val autofillId = node.autofillId
            if (autofillId != null) {
                val hints = node.autofillHints?.map { it.lowercase() } ?: emptyList()
                val idEntry = node.idEntry?.lowercase() ?: ""
                val hintText = node.hint?.lowercase() ?: ""
                val htmlAttrs = node.htmlInfo?.attributes
                    ?.joinToString(" ") { "${it.first}:${it.second}".lowercase() }
                    ?: ""
                val inputType = node.inputType

                val isPassword = hints.any { it.contains("password") } ||
                    isPasswordInputType(inputType) ||
                    idEntry.contains("password") ||
                    idEntry.contains("passwd") ||
                    idEntry.contains("pwd") ||
                    hintText.contains("密码") ||
                    hintText.contains("password") ||
                    htmlAttrs.contains("password")

                val isUsername = !isPassword && (
                    hints.any {
                        it == View.AUTOFILL_HINT_USERNAME ||
                            it == View.AUTOFILL_HINT_EMAIL_ADDRESS ||
                            it == View.AUTOFILL_HINT_PHONE ||
                            it.contains("user") ||
                            it.contains("email") ||
                            it.contains("phone")
                    } ||
                        idEntry.contains("user") ||
                        idEntry.contains("login") ||
                        idEntry.contains("email") ||
                        idEntry.contains("phone") ||
                        idEntry.contains("account")
                    )

                if (isPassword) {
                    out.passwordIds.add(autofillId)
                } else if (isUsername) {
                    out.usernameIds.add(autofillId)
                }
            }

            for (i in 0 until node.childCount) {
                traverseNode(node.getChildAt(i), out, depth + 1)
            }
        }

        private fun isPasswordInputType(inputType: Int): Boolean {
            val variation = inputType and InputType.TYPE_MASK_VARIATION
            val cls = inputType and InputType.TYPE_MASK_CLASS
            return cls == InputType.TYPE_CLASS_TEXT && (
                variation == InputType.TYPE_TEXT_VARIATION_PASSWORD ||
                    variation == InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD ||
                    variation == InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD
                ) || (cls == InputType.TYPE_CLASS_NUMBER &&
                variation == InputType.TYPE_NUMBER_VARIATION_PASSWORD)
        }

        private fun rankAccounts(
            accounts: List<AutofillAccountEntry>,
            pkgName: String,
            domains: List<String>,
        ): List<AutofillAccountEntry> {
            val pkgTail = if (pkgName.isNotEmpty()) pkgName.substringAfterLast('.') else ""
            return accounts.sortedByDescending { acc ->
                var score = 0
                for (d in domains) {
                    if (acc.websiteLower.contains(d) ||
                        acc.titleLower.contains(d) ||
                        acc.appNameLower.contains(d)
                    ) {
                        score += 10
                    }
                }
                if (pkgTail.length >= 3 && (
                        acc.titleLower.contains(pkgTail) ||
                            acc.appNameLower.contains(pkgTail) ||
                            acc.websiteLower.contains(pkgTail)
                        )
                ) {
                    score += 5
                }
                score
            }
        }
    }
}
