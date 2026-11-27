package com.basira.basira_ai

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class BasiraNotifService : NotificationListenerService() {
    companion object {
        val items = ArrayList<String>()
        fun add(s: String) {
            synchronized(items) {
                items.add(0, s)
                while (items.size > 40) items.removeAt(items.size - 1)
            }
        }
        fun snapshot(): List<String> = synchronized(items) { ArrayList(items) }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        try {
            if (sbn.packageName == packageName) return
            val ex = sbn.notification.extras
            val title = ex.getCharSequence("android.title")?.toString() ?: ""
            val text = ex.getCharSequence("android.text")?.toString() ?: ""
            if (title.isEmpty() && text.isEmpty()) return
            var app = sbn.packageName
            try {
                app = packageManager.getApplicationLabel(packageManager.getApplicationInfo(sbn.packageName, 0)).toString()
            } catch (e: Exception) {
            }
            add("$app|$title|$text")
        } catch (e: Exception) {
        }
    }
}
