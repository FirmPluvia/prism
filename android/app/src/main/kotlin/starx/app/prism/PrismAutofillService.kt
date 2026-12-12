package starx.app.prism

import android.app.assist.AssistStructure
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

    private data class ParsedFields(
        val usernameIds: MutableList<AutofillId> = mutableListOf(),
        val passwordIds: MutableList<AutofillId> = mutableListOf(),
        val webDomains: MutableList<String> = mutableListOf(),
    )

    override fun onFillRequest(
        request: FillRequest,
        cancellationSignal: CancellationSignal,
        callback: FillCallback,
    ) {
        val accounts = PrismAutofillBridge.snapshot()
        if (accounts.isEmpty()) {
            callback.onSuccess(null)
            return
        }

        val contexts = request.fillContexts
        if (contexts.isEmpty()) {
            callback.onSuccess(null)
            return
        }

        val structure = contexts.last().structure
        val parsed = ParsedFields()
        val windowCount = structure.windowNodeCount
        for (i in 0 until windowCount) {
            traverseNode(structure.getWindowNodeAt(i).rootViewNode, parsed)
        }

        if (parsed.usernameIds.isEmpty() && parsed.passwordIds.isEmpty()) {
            callback.onSuccess(null)
            return
        }

        val pkgName = structure.activityComponent?.packageName?.lowercase() ?: ""
        val ranked = rankAccounts(accounts, pkgName, parsed.webDomains)
        if (ranked.isEmpty()) {
            callback.onSuccess(null)
            return
        }

        val responseBuilder = FillResponse.Builder()
        var added = 0
        for (acc in ranked.take(12)) {
            val presentation = RemoteViews(
                packageName,
                android.R.layout.simple_list_item_2,
            ).apply {
                setTextViewText(android.R.id.text1, acc.title.ifEmpty { acc.primaryIdentifier })
                setTextViewText(android.R.id.text2, "棱镜 · ${acc.primaryIdentifier}")
            }

            val datasetBuilder = Dataset.Builder(presentation)
            var hasValue = false

            if (acc.primaryIdentifier.isNotEmpty()) {
                for (id in parsed.usernameIds) {
                    datasetBuilder.setValue(id, AutofillValue.forText(acc.primaryIdentifier))
                    hasValue = true
                }
            }
            if (acc.password.isNotEmpty()) {
                for (id in parsed.passwordIds) {
                    datasetBuilder.setValue(id, AutofillValue.forText(acc.password))
                    hasValue = true
                }
            }

            if (hasValue) {
                responseBuilder.addDataset(datasetBuilder.build())
                added++
            }
        }

        callback.onSuccess(if (added > 0) responseBuilder.build() else null)
    }

    override fun onSaveRequest(request: SaveRequest, callback: SaveCallback) {
        callback.onSuccess()
    }

    private fun traverseNode(node: AssistStructure.ViewNode, out: ParsedFields) {
        node.webDomain?.takeIf { it.isNotBlank() }?.let { domain ->
            out.webDomains.add(domain.lowercase())
        }

        val autofillId = node.autofillId
        if (autofillId != null) {
            val hints = node.autofillHints?.map { it.lowercase() } ?: emptyList()
            val hintText = (node.hint ?: "").lowercase()
            val idEntry = (node.idEntry ?: "").lowercase()
            val inputType = node.inputType

            val isPassword = hints.any { it.contains("password") } ||
                isPasswordInputType(inputType) ||
                hintText.contains("password") ||
                hintText.contains("密码") ||
                idEntry.contains("password") ||
                idEntry.contains("passwd")

            val isUsername = !isPassword && (
                hints.any {
                    it.contains("username") ||
                        it.contains("email") ||
                        it.contains("phone")
                } ||
                    hintText.contains("email") ||
                    hintText.contains("user") ||
                    hintText.contains("account") ||
                    hintText.contains("phone") ||
                    hintText.contains("账号") ||
                    hintText.contains("邮箱") ||
                    hintText.contains("手机") ||
                    idEntry.contains("email") ||
                    idEntry.contains("user") ||
                    idEntry.contains("login") ||
                    idEntry.contains("account")
                )

            if (isPassword) {
                out.passwordIds.add(autofillId)
            } else if (isUsername) {
                out.usernameIds.add(autofillId)
            }
        }

        for (i in 0 until node.childCount) {
            traverseNode(node.getChildAt(i), out)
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
        return accounts.sortedByDescending { acc ->
            var score = 0
            val site = acc.website.lowercase()
            val title = acc.title.lowercase()
            val app = acc.appName.lowercase()
            for (d in domains) {
                if (site.contains(d) || title.contains(d) || app.contains(d)) {
                    score += 10
                }
            }
            if (pkgName.isNotEmpty()) {
                val pkgTail = pkgName.substringAfterLast('.')
                if (pkgTail.length >= 3 && (title.contains(pkgTail) || app.contains(pkgTail) || site.contains(pkgTail))) {
                    score += 5
                }
            }
            score
        }
    }
}
