package com.example.sarthi_app

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/** Presses WhatsApp's Send button, but only for 25 seconds after Sarthi asks (armed). */
class SarthiAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile
        var armed: Long = 0L
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (System.currentTimeMillis() - armed > 25000L) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg != "com.whatsapp" && pkg != "com.whatsapp.w4b") return
        val root = rootInActiveWindow ?: return
        var target: AccessibilityNodeInfo? =
            root.findAccessibilityNodeInfosByViewId(pkg + ":id/send")?.firstOrNull()
        if (target == null) target = findByDesc(root)
        if (target != null) {
            var node: AccessibilityNodeInfo? = target
            while (node != null && !node.isClickable) node = node.parent
            if (node != null && node.performAction(AccessibilityNodeInfo.ACTION_CLICK)) {
                armed = 0L
            }
        }
    }

    private fun findByDesc(node: AccessibilityNodeInfo?): AccessibilityNodeInfo? {
        if (node == null) return null
        val d = node.contentDescription?.toString()?.lowercase() ?: ""
        if (d == "send" || d == "भेजें") return node
        for (i in 0 until node.childCount) {
            val r = findByDesc(node.getChild(i))
            if (r != null) return r
        }
        return null
    }

    override fun onInterrupt() {}
}
