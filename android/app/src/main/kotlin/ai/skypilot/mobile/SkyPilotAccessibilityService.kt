package ai.skypilot.mobile

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.graphics.Path
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * Strictly opt-in Android Accessibility Service for SKYPILOT AI.
 * Active ONLY when the user manually enables it in Android Settings -> Accessibility.
 * Skips password fields so sensitive credentials are never read or exposed.
 */
class SkyPilotAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile
        var instance: SkyPilotAccessibilityService? = null
            private set

        val isEnabled: Boolean
            get() = instance != null
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Passive by design — only acts when explicitly invoked by the user's command.
    }

    override fun onInterrupt() {
        // Nothing to clean up.
    }

    override fun onDestroy() {
        if (instance === this) {
            instance = null
        }
        super.onDestroy()
    }

    fun performGlobal(action: String): Boolean {
        return when (action.lowercase().trim()) {
            "back" -> performGlobalAction(GLOBAL_ACTION_BACK)
            "home" -> performGlobalAction(GLOBAL_ACTION_HOME)
            "recents" -> performGlobalAction(GLOBAL_ACTION_RECENTS)
            "notifications" -> performGlobalAction(GLOBAL_ACTION_NOTIFICATIONS)
            "quick_settings" -> performGlobalAction(GLOBAL_ACTION_QUICK_SETTINGS)
            "lock" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                performGlobalAction(GLOBAL_ACTION_LOCK_SCREEN)
            } else {
                false
            }
            "screenshot" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                performGlobalAction(GLOBAL_ACTION_TAKE_SCREENSHOT)
            } else {
                false
            }
            else -> false
        }
    }

    fun readScreenElements(maxItems: Int = 35): List<Map<String, Any>> {
        val root = rootInActiveWindow ?: return emptyList()
        val results = mutableListOf<Map<String, Any>>()

        fun walk(node: AccessibilityNodeInfo?) {
            if (node == null || results.size >= maxItems) return
            if (node.isPassword) return // Never inspect password fields!

            val label = (node.text?.toString() ?: node.contentDescription?.toString() ?: "").trim()
            val clickable = node.isClickable || node.isEditable
            if (label.isNotEmpty() && (clickable || results.size < 25)) {
                val rect = Rect()
                node.getBoundsInScreen(rect)
                results.add(
                    mapOf(
                        "label" to label.take(80),
                        "clickable" to node.isClickable,
                        "editable" to node.isEditable,
                        "class" to (node.className?.toString()?.substringAfterLast('.') ?: "View"),
                        "x" to rect.centerX(),
                        "y" to rect.centerY(),
                    )
                )
            }
            for (i in 0 until node.childCount) {
                if (results.size >= maxItems) break
                walk(node.getChild(i))
            }
        }

        walk(root)
        return results
    }

    fun clickByText(query: String): Boolean {
        val target = query.trim().lowercase()
        if (target.isEmpty()) return false
        val root = rootInActiveWindow ?: return false

        fun findAndClick(node: AccessibilityNodeInfo?): Boolean {
            if (node == null || node.isPassword) return false
            val text = (node.text?.toString() ?: "").trim().lowercase()
            val desc = (node.contentDescription?.toString() ?: "").trim().lowercase()
            val matched = text == target || desc == target ||
                (target.length >= 2 && (text.contains(target) || desc.contains(target)))
            if (matched) {
                var current: AccessibilityNodeInfo? = node
                repeat(4) {
                    if (current != null && current!!.isClickable) {
                        return current!!.performAction(AccessibilityNodeInfo.ACTION_CLICK)
                    }
                    current = current?.parent
                }
                // Fallback: gesture tap at node center
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    val rect = Rect()
                    node.getBoundsInScreen(rect)
                    if (!rect.isEmpty) {
                        return tapAt(rect.centerX().toFloat(), rect.centerY().toFloat())
                    }
                }
            }
            for (i in 0 until node.childCount) {
                if (findAndClick(node.getChild(i))) return true
            }
            return false
        }

        return findAndClick(root)
    }

    fun typeIntoFocused(text: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val focused = root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT) ?: run {
            var found: AccessibilityNodeInfo? = null
            fun findEditable(node: AccessibilityNodeInfo?) {
                if (node == null || found != null) return
                if (node.isEditable && !node.isPassword) {
                    found = node
                    return
                }
                for (i in 0 until node.childCount) findEditable(node.getChild(i))
            }
            findEditable(root)
            found
        } ?: return false

        if (focused.isPassword) return false
        val args = Bundle().apply {
            putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, text)
        }
        return focused.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)
    }

    fun scroll(direction: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return false
        val dm = resources.displayMetrics
        val cx = dm.widthPixels / 2f
        val startY: Float
        val endY: Float
        when (direction.lowercase().trim()) {
            "up" -> {
                startY = dm.heightPixels * 0.30f
                endY = dm.heightPixels * 0.78f
            }
            else -> {
                startY = dm.heightPixels * 0.78f
                endY = dm.heightPixels * 0.28f
            }
        }
        val path = Path().apply {
            moveTo(cx, startY)
            lineTo(cx, endY)
        }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 260))
            .build()
        return dispatchGesture(gesture, null, null)
    }

    private fun tapAt(x: Float, y: Float): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return false
        val path = Path().apply { moveTo(x, y) }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 80))
            .build()
        return dispatchGesture(gesture, null, null)
    }
}
