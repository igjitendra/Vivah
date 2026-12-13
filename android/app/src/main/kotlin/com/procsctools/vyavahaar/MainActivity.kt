package com.procsctools.vyavahaar

import android.Manifest
import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.hardware.biometrics.BiometricPrompt
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.speech.RecognizerIntent
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import com.google.android.play.core.review.ReviewManagerFactory
import com.procsctools.vyavahaar.widgets.VyavahaarWidgetData
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.procsctools.vyavahaar/native"
        private const val REQ_NOTIFICATIONS = 1041
        private const val REQ_VOICE = 1042
        private const val REQ_KEYGUARD = 1043
        private const val REQ_PLAY_UPDATE = 1044
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingVoiceResult: MethodChannel.Result? = null
    private var pendingBiometricResult: MethodChannel.Result? = null
    private var pendingRoute: String? = null
    private var methodChannel: MethodChannel? = null

    private fun extractRoutePayload(intent: Intent?): String? {
        if (intent == null) return null
        val fromExtra = intent.getStringExtra(VyavahaarNotificationHelper.EXTRA_ROUTE)
        val uri = intent.data
        val fromUriQuery = uri?.getQueryParameter("route")
        val scheme = uri?.scheme?.lowercase()
        val host = uri?.host?.lowercase()
        val cleanPath = uri?.path?.trimEnd('/') ?: ""
        val fromQuickPath = if (scheme == "vyavahaar" && host == "quick") {
            when (cleanPath) {
                "/mila" -> "/entry/new?direction=received"
                "/diya" -> "/entry/new?direction=given"
                "/scan" -> "/scan-event"
                "/nauta" -> "/nauta"
                "/counter" -> "/counter"
                "/reminders" -> "/reminders"
                "/events" -> "/events"
                "/event/new" -> "/event/new"
                "/people" -> "/people"
                "/bahi" -> "/bahi"
                else -> "/"
            }
        } else {
            null
        }
        val rawRoute = when {
            !fromExtra.isNullOrBlank() -> fromExtra
            !fromUriQuery.isNullOrBlank() -> fromUriQuery
            !fromQuickPath.isNullOrBlank() -> fromQuickPath
            else -> return null
        }
        val isQuick = intent.getBooleanExtra(VyavahaarWidgetData.EXTRA_QUICK_ISOLATED, false) ||
            uri?.scheme == "vyavahaar" ||
            intent.action == VyavahaarWidgetData.ACTION_QUICK_ROUTE
        return if (isQuick && rawRoute != "/") {
            "__quick__:$rawRoute"
        } else {
            rawRoute
        }
    }

    private fun ensureAppShortcuts() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N_MR1) return
        try {
            val sm = getSystemService(ShortcutManager::class.java) ?: return
            if (sm.manifestShortcuts.isNotEmpty()) return

            fun buildShortcut(
                id: String,
                shortRes: Int,
                longRes: Int,
                iconRes: Int,
                uriStr: String,
                rank: Int
            ): ShortcutInfo {
                val shortcutIntent = Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse(uriStr),
                    this,
                    MainActivity::class.java
                )
                return ShortcutInfo.Builder(this, id)
                    .setShortLabel(getString(shortRes))
                    .setLongLabel(getString(longRes))
                    .setIcon(Icon.createWithResource(this, iconRes))
                    .setIntent(shortcutIntent)
                    .setRank(rank)
                    .build()
            }

            sm.dynamicShortcuts = listOf(
                buildShortcut(
                    "shortcut_mila",
                    R.string.shortcut_mila_short,
                    R.string.shortcut_mila_long,
                    R.drawable.ic_shortcut_mila,
                    "vyavahaar://quick/mila",
                    0
                ),
                buildShortcut(
                    "shortcut_diya",
                    R.string.shortcut_diya_short,
                    R.string.shortcut_diya_long,
                    R.drawable.ic_shortcut_diya,
                    "vyavahaar://quick/diya",
                    1
                ),
                buildShortcut(
                    "shortcut_qr",
                    R.string.shortcut_qr_short,
                    R.string.shortcut_qr_long,
                    R.drawable.ic_shortcut_qr,
                    "vyavahaar://quick/scan",
                    2
                ),
                buildShortcut(
                    "shortcut_nauta",
                    R.string.shortcut_nauta_short,
                    R.string.shortcut_nauta_long,
                    R.drawable.ic_shortcut_nauta,
                    "vyavahaar://quick/nauta",
                    3
                )
            )
        } catch (_: Throwable) {}
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pendingRoute = extractRoutePayload(intent)
        VyavahaarNotificationHelper.ensureChannels(this)
        ensureAppShortcuts()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val route = extractRoutePayload(intent)
        if (!route.isNullOrBlank()) {
            if (methodChannel != null) {
                pendingRoute = null
                methodChannel?.invokeMethod("onNotificationRoute", route)
            } else {
                pendingRoute = route
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialRoute" -> {
                    val r = pendingRoute
                    pendingRoute = null
                    result.success(r)
                }
                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.POST_NOTIFICATIONS
                        ) == PackageManager.PERMISSION_GRANTED
                        if (granted) {
                            result.success(true)
                        } else {
                            pendingPermissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_NOTIFICATIONS
                            )
                        }
                    } else {
                        result.success(true)
                    }
                }
                "showLiveCountdown" -> {
                    val title = call.argument<String>("title") ?: ""
                    val subtitle = call.argument<String>("subtitle") ?: ""
                    val daysBadge = call.argument<String>("daysBadge")
                    val targetMillis = call.argument<Number>("targetEpochMillis")?.toLong() ?: 0L
                    val steps = call.argument<List<String>>("steps") ?: emptyList()
                    val bannerPath = call.argument<String>("bannerImagePath")
                    val openRoute = call.argument<String>("openRoute") ?: "/events"
                    val counterRoute = call.argument<String>("counterRoute") ?: "/counter"
                    val actionOpen = call.argument<String>("actionOpenLabel") ?: "Open"
                    val actionCounter = call.argument<String>("actionCounterLabel") ?: "Counter"
                    val actionClose = call.argument<String>("actionCloseLabel") ?: "Close"
                    val eventKey = call.argument<String>("eventKey")
                    val forceShow = call.argument<Boolean>("forceShow") ?: false
                    VyavahaarNotificationHelper.showLiveCountdownNotification(
                        context = this,
                        title = title,
                        subtitle = subtitle,
                        daysBadge = daysBadge,
                        targetEpochMillis = targetMillis,
                        steps = steps,
                        bannerImagePath = bannerPath,
                        openRoute = openRoute,
                        counterRoute = counterRoute,
                        actionOpenLabel = actionOpen,
                        actionCounterLabel = actionCounter,
                        actionCloseLabel = actionClose,
                        eventKey = eventKey,
                        forceShow = forceShow
                    )
                    result.success(true)
                }
                "scheduleLiveCountdownStart" -> {
                    val title = call.argument<String>("title") ?: ""
                    val subtitle = call.argument<String>("subtitle") ?: ""
                    val daysBadge = call.argument<String>("daysBadge")
                    val targetMillis = call.argument<Number>("targetEpochMillis")?.toLong() ?: 0L
                    val steps = call.argument<List<String>>("steps") ?: emptyList()
                    val bannerPath = call.argument<String>("bannerImagePath")
                    val openRoute = call.argument<String>("openRoute") ?: "/events"
                    val counterRoute = call.argument<String>("counterRoute") ?: "/counter"
                    val actionOpen = call.argument<String>("actionOpenLabel") ?: "Open"
                    val actionCounter = call.argument<String>("actionCounterLabel") ?: "Counter"
                    val actionClose = call.argument<String>("actionCloseLabel") ?: "Close"
                    val eventKey = call.argument<String>("eventKey")
                    VyavahaarNotificationHelper.scheduleLiveCountdownStart(
                        context = this,
                        title = title,
                        subtitle = subtitle,
                        daysBadge = daysBadge,
                        targetEpochMillis = targetMillis,
                        steps = steps,
                        bannerImagePath = bannerPath,
                        openRoute = openRoute,
                        counterRoute = counterRoute,
                        actionOpenLabel = actionOpen,
                        actionCounterLabel = actionCounter,
                        actionCloseLabel = actionClose,
                        eventKey = eventKey
                    )
                    result.success(true)
                }
                "cancelLiveCountdown" -> {
                    VyavahaarNotificationHelper.cancelLiveNotification(this)
                    result.success(true)
                }
                "cancelScheduledLiveCountdownStart" -> {
                    VyavahaarNotificationHelper.cancelScheduledLiveCountdownStart(this)
                    result.success(true)
                }
                "showBigAlert" -> {
                    val id = call.argument<Int>("id") ?: 9200
                    val title = call.argument<String>("title") ?: "Vyavahaar"
                    val body = call.argument<String>("body") ?: ""
                    val badge = call.argument<String>("badge")
                    val steps = call.argument<List<String>>("steps") ?: emptyList()
                    val route = call.argument<String>("route")
                    val bannerPath = call.argument<String>("bannerImagePath")
                    val actionPrimary = call.argument<String>("actionPrimaryLabel")
                    val snoozeLabel = call.argument<String>("snoozeLabel")
                    val reminderId = call.argument<String>("reminderId")
                    VyavahaarNotificationHelper.showBigAlertNotification(
                        context = this,
                        id = id,
                        title = title,
                        body = body,
                        badge = badge,
                        steps = steps,
                        route = route,
                        bannerImagePath = bannerPath,
                        actionPrimaryLabel = actionPrimary,
                        snoozeLabel = snoozeLabel,
                        reminderId = reminderId
                    )
                    result.success(true)
                }
                "scheduleAlert" -> {
                    val id = call.argument<Int>("id") ?: 9300
                    val title = call.argument<String>("title") ?: "Vyavahaar"
                    val body = call.argument<String>("body") ?: ""
                    val badge = call.argument<String>("badge")
                    val steps = call.argument<List<String>>("steps") ?: emptyList()
                    val triggerAt = call.argument<Number>("triggerAtEpochMillis")?.toLong() ?: 0L
                    val route = call.argument<String>("route")
                    val bannerPath = call.argument<String>("bannerImagePath")
                    val actionPrimary = call.argument<String>("actionPrimaryLabel")
                    val snoozeLabel = call.argument<String>("snoozeLabel")
                    val reminderId = call.argument<String>("reminderId")
                    VyavahaarNotificationHelper.scheduleAlert(
                        context = this,
                        id = id,
                        title = title,
                        body = body,
                        badge = badge,
                        steps = steps,
                        triggerAtEpochMillis = triggerAt,
                        route = route,
                        bannerImagePath = bannerPath,
                        actionPrimaryLabel = actionPrimary,
                        snoozeLabel = snoozeLabel,
                        reminderId = reminderId
                    )
                    result.success(true)
                }
                "cancelAlert" -> {
                    val id = call.argument<Int>("id") ?: 9300
                    VyavahaarNotificationHelper.cancelScheduledAlert(this, id)
                    result.success(true)
                }
                "reconcileAlerts" -> {
                    val activeList = call.argument<List<Number>>("activeIds") ?: emptyList()
                    val activeSet = activeList.map { it.toInt() }.toSet()
                    VyavahaarNotificationHelper.reconcileScheduledAlertIds(this, activeSet)
                    result.success(true)
                }
                "consumePendingSnoozes" -> {
                    result.success(VyavahaarNotificationHelper.consumePendingSnoozes(this))
                }
                "startVoiceInput" -> {
                    val localeTag = call.argument<String>("locale") ?: "hi-IN"
                    val prompt = call.argument<String>("prompt") ?: "बोलें..."
                    val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                        putExtra(
                            RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                            RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                        )
                        putExtra(RecognizerIntent.EXTRA_LANGUAGE, localeTag)
                        putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
                    }
                    try {
                        pendingVoiceResult = result
                        startActivityForResult(intent, REQ_VOICE)
                    } catch (_: Throwable) {
                        pendingVoiceResult = null
                        result.success(null)
                    }
                }
                "canUseBiometrics" -> {
                    val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
                    val secure = km?.isDeviceSecure == true
                    val hasBiometricApi = Build.VERSION.SDK_INT >= Build.VERSION_CODES.P
                    result.success(secure && hasBiometricApi)
                }
                "authenticateBiometric" -> {
                    val title = call.argument<String>("title") ?: "Vyavahaar"
                    val cancelLabel = call.argument<String>("cancelLabel") ?: "Cancel"
                    authenticateUser(title, cancelLabel, result)
                }
                "syncWidgets" -> {
                    val milaPaise = call.argument<Number>("milaPaise")?.toLong() ?: 0L
                    val diyaPaise = call.argument<Number>("diyaPaise")?.toLong() ?: 0L
                    val entryCount = call.argument<Number>("entryCount")?.toInt() ?: 0
                    val peopleCount = call.argument<Number>("peopleCount")?.toInt() ?: 0
                    val pendingReminders = call.argument<Number>("pendingReminders")?.toInt() ?: 0
                    val nextEventId = call.argument<String>("nextEventId")
                    val nextEventTitle = call.argument<String>("nextEventTitle")
                    val nextEventDate = call.argument<String>("nextEventDate")
                    val nextEventVenue = call.argument<String>("nextEventVenue")
                    val nextEventDaysLeft = call.argument<Number>("nextEventDaysLeft")?.toInt() ?: -1
                    val langCode = call.argument<String>("langCode") ?: "hi"
                    VyavahaarWidgetData.saveAndRefresh(
                        context = this,
                        milaPaise = milaPaise,
                        diyaPaise = diyaPaise,
                        entryCount = entryCount,
                        peopleCount = peopleCount,
                        pendingReminders = pendingReminders,
                        nextEventId = nextEventId,
                        nextEventTitle = nextEventTitle,
                        nextEventDate = nextEventDate,
                        nextEventVenue = nextEventVenue,
                        nextEventDaysLeft = nextEventDaysLeft,
                        langCode = langCode
                    )
                    result.success(true)
                }
                "requestInAppReview" -> {
                    try {
                        val manager = ReviewManagerFactory.create(this)
                        manager.requestReviewFlow().addOnCompleteListener { requestTask ->
                            if (requestTask.isSuccessful) {
                                val reviewInfo = requestTask.result
                                manager.launchReviewFlow(this, reviewInfo)
                                    .addOnCompleteListener {
                                        result.success(true)
                                    }
                            } else {
                                result.success(false)
                            }
                        }
                    } catch (_: Throwable) {
                        result.success(false)
                    }
                }
                "checkPlayInAppUpdate" -> {
                    val forceImmediate = call.argument<Boolean>("immediate") ?: false
                    try {
                        val appUpdateManager = AppUpdateManagerFactory.create(this)
                        appUpdateManager.appUpdateInfo.addOnSuccessListener { info ->
                            if (info.installStatus() == InstallStatus.DOWNLOADED) {
                                try {
                                    appUpdateManager.completeUpdate()
                                    result.success("completed")
                                } catch (_: Throwable) {
                                    result.success("available")
                                }
                                return@addOnSuccessListener
                            }
                            val available = info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE
                            val updateType = when {
                                forceImmediate && info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE) ->
                                    AppUpdateType.IMMEDIATE
                                info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE) ->
                                    AppUpdateType.FLEXIBLE
                                info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE) ->
                                    AppUpdateType.IMMEDIATE
                                else -> -1
                            }
                            if (available && updateType != -1) {
                                try {
                                    appUpdateManager.startUpdateFlowForResult(
                                        info,
                                        this,
                                        AppUpdateOptions.newBuilder(updateType).build(),
                                        REQ_PLAY_UPDATE
                                    )
                                    result.success("started")
                                } catch (_: Throwable) {
                                    result.success("available")
                                }
                            } else if (available) {
                                result.success("available")
                            } else {
                                result.success("none")
                            }
                        }.addOnFailureListener {
                            result.success("unavailable")
                        }
                    } catch (_: Throwable) {
                        result.success("unavailable")
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun authenticateUser(
        title: String,
        cancelLabel: String,
        result: MethodChannel.Result
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            try {
                val promptBuilder = BiometricPrompt.Builder(this)
                    .setTitle(title)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    promptBuilder.setDeviceCredentialAllowed(true)
                } else {
                    promptBuilder.setNegativeButton(
                        cancelLabel,
                        mainExecutor
                    ) { _, _ -> result.success(false) }
                }
                val prompt = promptBuilder.build()
                val cancelSignal = CancellationSignal()
                prompt.authenticate(
                    cancelSignal,
                    mainExecutor,
                    object : BiometricPrompt.AuthenticationCallback() {
                        override fun onAuthenticationSucceeded(
                            authResult: BiometricPrompt.AuthenticationResult?
                        ) {
                            result.success(true)
                        }

                        override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) {
                            result.success(false)
                        }
                    }
                )
                return
            } catch (_: Throwable) {
            }
        }

        val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP && km?.isDeviceSecure == true) {
            @Suppress("DEPRECATION")
            val intent = km.createConfirmDeviceCredentialIntent(title, "")
            if (intent != null) {
                pendingBiometricResult = result
                @Suppress("DEPRECATION")
                startActivityForResult(intent, REQ_KEYGUARD)
                return
            }
        }
        result.success(false)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_VOICE) {
            val spoken = if (resultCode == Activity.RESULT_OK) {
                data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
            } else {
                null
            }
            pendingVoiceResult?.success(spoken)
            pendingVoiceResult = null
        } else if (requestCode == REQ_KEYGUARD) {
            pendingBiometricResult?.success(resultCode == Activity.RESULT_OK)
            pendingBiometricResult = null
        }
    }
}
