package starx.app.prism

import java.util.concurrent.CopyOnWriteArrayList

data class AutofillAccountEntry(
    val id: String,
    val title: String,
    val username: String,
    val email: String,
    val password: String,
    val website: String,
    val appName: String,
) {
    val primaryIdentifier: String
        get() = when {
            username.isNotEmpty() -> username
            email.isNotEmpty() -> email
            else -> title
        }
}

object PrismAutofillBridge {
    private val unlockedAccounts = CopyOnWriteArrayList<AutofillAccountEntry>()

    fun syncAccounts(rawList: List<Map<String, Any?>>) {
        val next = rawList.mapNotNull { m ->
            val id = m["id"] as? String ?: return@mapNotNull null
            val title = m["title"] as? String ?: ""
            val username = m["username"] as? String ?: ""
            val email = m["email"] as? String ?: ""
            val password = m["password"] as? String ?: ""
            val website = m["website"] as? String ?: ""
            val appName = m["appName"] as? String ?: ""
            if (username.isEmpty() && email.isEmpty() && password.isEmpty()) {
                return@mapNotNull null
            }
            AutofillAccountEntry(
                id = id,
                title = title,
                username = username,
                email = email,
                password = password,
                website = website,
                appName = appName,
            )
        }
        unlockedAccounts.clear()
        unlockedAccounts.addAll(next)
    }

    fun clear() {
        unlockedAccounts.clear()
    }

    fun snapshot(): List<AutofillAccountEntry> = unlockedAccounts.toList()
}
