package com.basira.basira_ai

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

class BasiraAccService : AccessibilityService() {
    companion object {
        var instance: BasiraAccService? = null
    }

    override fun onServiceConnected() {
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {}

    override fun onInterrupt() {}

    override fun onUnbind(intent: android.content.Intent?): Boolean {
        instance = null
        return super.onUnbind(intent)
    }

    private fun collect(n: AccessibilityNodeInfo?, out: MutableList<String>, depth: Int) {
        if (n == null || depth > 40 || out.size > 300) return
        val t = n.text?.toString() ?: n.contentDescription?.toString()
        if (!t.isNullOrBlank()) out.add(t.trim())
        for (i in 0 until n.childCount) collect(n.getChild(i), out, depth + 1)
    }

    fun screenText(): String {
        val out = ArrayList<String>()
        collect(rootInActiveWindow, out, 0)
        return out.joinToString("\n")
    }

    private fun clickNode(n: AccessibilityNodeInfo?): Boolean {
        var c = n
        var k = 0
        while (c != null && k < 6) {
            if (c.isClickable) return c.performAction(AccessibilityNodeInfo.ACTION_CLICK)
            c = c.parent
            k++
        }
        return false
    }

    fun clickText(text: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val nodes = root.findAccessibilityNodeInfosByText(text)
        if (nodes == null || nodes.isEmpty()) return false
        for (n in nodes) {
            if (clickNode(n)) return true
        }
        return false
    }

    fun global(kind: String): Boolean {
        val a = when (kind) {
            "back" -> GLOBAL_ACTION_BACK
            "home" -> GLOBAL_ACTION_HOME
            "recents" -> GLOBAL_ACTION_RECENTS
            "notifications" -> GLOBAL_ACTION_NOTIFICATIONS
            else -> return false
        }
        return performGlobalAction(a)
    }

    fun scroll(forward: Boolean): Boolean {
        val root = rootInActiveWindow ?: return false
        val act = if (forward) AccessibilityNodeInfo.ACTION_SCROLL_FORWARD else AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD
        val stack = ArrayList<AccessibilityNodeInfo>()
        stack.add(root)
        var i = 0
        while (i < stack.size && i < 400) {
            val n = stack[i++]
            if (n.isScrollable && n.performAction(act)) return true
            for (j in 0 until n.childCount) {
                val c = n.getChild(j)
                if (c != null) stack.add(c)
            }
        }
        return false
    }
}
