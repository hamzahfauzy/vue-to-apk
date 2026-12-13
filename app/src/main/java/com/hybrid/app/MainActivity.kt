package com.boilerplate.webview
import android.Manifest
import android.annotation.SuppressLint
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import android.webkit.GeolocationPermissions
import android.webkit.PermissionRequest
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Toast
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen

import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import androidx.webkit.WebViewAssetLoader

class MainActivity : ComponentActivity() {

    companion object {
        private const val APP_ASSET_HOST =
            "appassets.androidplatform.net"
    }

    private lateinit var webView: WebView
    private lateinit var assetLoader: WebViewAssetLoader

    private val startUrl =
        "https://appassets.androidplatform.net/assets/www/index.html"

    private var fileUploadCallback: ValueCallback<Array<Uri>>? = null

    private var pendingWebPermission: PermissionRequest? = null

    private var pendingGeoCallback: GeolocationPermissions.Callback? = null
    private var pendingGeoOrigin: String? = null

    // =========================================================
    // ACTIVITY RESULT: FILE PICKER
    // =========================================================

    private val filePickerLauncher =
        registerForActivityResult(
            ActivityResultContracts.StartActivityForResult()
        ) { result ->

            val callback = fileUploadCallback
            fileUploadCallback = null

            if (callback == null) return@registerForActivityResult

            if (result.resultCode == RESULT_OK) {

                val data = result.data

                val results = when {
                    data?.clipData != null -> {
                        val clipData = data.clipData!!
                        Array(clipData.itemCount) { index ->
                            clipData.getItemAt(index).uri
                        }
                    }

                    data?.data != null -> {
                        arrayOf(data.data!!)
                    }

                    else -> null
                }

                callback.onReceiveValue(results)

            } else {
                callback.onReceiveValue(null)
            }
        }

    // =========================================================
    // ACTIVITY RESULT: CAMERA PERMISSION
    // =========================================================

    private val cameraPermissionLauncher =
        registerForActivityResult(
            ActivityResultContracts.RequestMultiplePermissions()
        ) { permissions ->

            val request = pendingWebPermission
            pendingWebPermission = null

            if (request == null) return@registerForActivityResult

            val granted = permissions.values.all { it }

            if (granted) {
                request.grant(request.resources)
            } else {
                request.deny()
                showToast("Izin kamera atau mikrofon ditolak.")
            }
        }

    // =========================================================
    // ACTIVITY RESULT: LOCATION PERMISSION
    // =========================================================

    private val locationPermissionLauncher =
        registerForActivityResult(
            ActivityResultContracts.RequestMultiplePermissions()
        ) { permissions ->

            val callback = pendingGeoCallback
            val origin = pendingGeoOrigin

            pendingGeoCallback = null
            pendingGeoOrigin = null

            if (callback == null || origin == null) {
                return@registerForActivityResult
            }

            val granted =
                permissions.values.any { it }

            callback.invoke(
                origin,
                granted,
                false
            )
        }

    // =========================================================
    // ON CREATE
    // =========================================================

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)

        setupAssetLoader()
        setupWebView()
        setupBackButton()

        webView.loadUrl(startUrl)
    }

    // =========================================================
    // WEBVIEW ASSET LOADER
    // =========================================================

    private fun setupAssetLoader() {

        assetLoader = WebViewAssetLoader.Builder()
            .addPathHandler(
                "/assets/",
                WebViewAssetLoader.AssetsPathHandler(this)
            )
            .build()
    }

    // =========================================================
    // WEBVIEW CONFIGURATION
    // =========================================================

    @SuppressLint("SetJavaScriptEnabled")
    private fun setupWebView() {

        webView = WebView(this)

        setContentView(webView)

        webView.settings.apply {

            javaScriptEnabled = true
            domStorageEnabled = true

            allowFileAccess = false
            allowContentAccess = true

            javaScriptCanOpenWindowsAutomatically = false
            setSupportMultipleWindows(false)

            builtInZoomControls = false
            displayZoomControls = false
            setSupportZoom(false)

            cacheMode = WebSettings.LOAD_DEFAULT

            mediaPlaybackRequiresUserGesture = false

            mixedContentMode =
                WebSettings.MIXED_CONTENT_NEVER_ALLOW

            databaseEnabled = true
        }

        webView.webViewClient = createWebViewClient()
        webView.webChromeClient = createWebChromeClient()

        webView.setDownloadListener { url, _, _, _, _ ->

            openExternalUrl(url)
        }
    }

    // =========================================================
    // WEBVIEW CLIENT
    // =========================================================

    private fun createWebViewClient(): WebViewClient {

        return object : WebViewClient() {

            override fun shouldInterceptRequest(
                view: WebView,
                request: WebResourceRequest
            ): WebResourceResponse? {

                return assetLoader.shouldInterceptRequest(
                    request.url
                )
            }

            override fun shouldOverrideUrlLoading(
                view: WebView,
                request: WebResourceRequest
            ): Boolean {

                val uri = request.url

                if (
                    uri.scheme == "https" &&
                    uri.host == APP_ASSET_HOST
                ) {
                    return false
                }

                openExternalUrl(uri.toString())

                return true
            }

            override fun onReceivedError(
                view: WebView,
                request: WebResourceRequest,
                error: WebResourceError
            ) {

                super.onReceivedError(
                    view,
                    request,
                    error
                )

                if (request.isForMainFrame) {
                    showToast(
                        "Gagal memuat halaman aplikasi."
                    )
                }
            }
        }
    }

    // =========================================================
    // WEB CHROME CLIENT
    // =========================================================

    private fun createWebChromeClient(): WebChromeClient {

        return object : WebChromeClient() {

            // -------------------------------------------------
            // FILE UPLOAD
            // -------------------------------------------------

            override fun onShowFileChooser(
                webView: WebView,
                filePathCallback: ValueCallback<Array<Uri>>,
                fileChooserParams: FileChooserParams
            ): Boolean {

                fileUploadCallback?.onReceiveValue(null)

                fileUploadCallback = filePathCallback

                return try {

                    val intent = fileChooserParams.createIntent()

                    filePickerLauncher.launch(intent)

                    true

                } catch (e: Exception) {

                    fileUploadCallback = null
                    filePathCallback.onReceiveValue(null)

                    showToast("Tidak dapat membuka file picker.")

                    false
                }
            }

            // -------------------------------------------------
            // CAMERA / MICROPHONE
            // -------------------------------------------------

            override fun onPermissionRequest(
                request: PermissionRequest
            ) {

                runOnUiThread {

                    if (!isTrustedOrigin(request.origin)) {
                        request.deny()
                        return@runOnUiThread
                    }

                    val resources = request.resources

                    val supportedResources = resources.all {
                        it == PermissionRequest.RESOURCE_VIDEO_CAPTURE ||
                        it == PermissionRequest.RESOURCE_AUDIO_CAPTURE
                    }

                    if (!supportedResources || resources.isEmpty()) {
                        request.deny()
                        return@runOnUiThread
                    }

                    val permissions = mutableListOf<String>()

                    if (
                        PermissionRequest.RESOURCE_VIDEO_CAPTURE
                            in resources
                    ) {
                        permissions.add(
                            Manifest.permission.CAMERA
                        )
                    }

                    if (
                        PermissionRequest.RESOURCE_AUDIO_CAPTURE
                            in resources
                    ) {
                        permissions.add(
                            Manifest.permission.RECORD_AUDIO
                        )
                    }

                    val missingPermissions = permissions.filter {
                        ContextCompat.checkSelfPermission(
                            this@MainActivity,
                            it
                        ) != PackageManager.PERMISSION_GRANTED
                    }

                    if (missingPermissions.isEmpty()) {

                        request.grant(resources)

                    } else {

                        pendingWebPermission?.deny()

                        pendingWebPermission = request

                        cameraPermissionLauncher.launch(
                            missingPermissions.toTypedArray()
                        )
                    }
                }
            }

            // -------------------------------------------------
            // GEOLOCATION
            // -------------------------------------------------

            override fun onGeolocationPermissionsShowPrompt(
                origin: String,
                callback: GeolocationPermissions.Callback
            ) {

                if (!isTrustedOrigin(Uri.parse(origin))) {
                    callback.invoke(origin, false, false)
                    return
                }

                val fineGranted =
                    ContextCompat.checkSelfPermission(
                        this@MainActivity,
                        Manifest.permission.ACCESS_FINE_LOCATION
                    ) == PackageManager.PERMISSION_GRANTED

                val coarseGranted =
                    ContextCompat.checkSelfPermission(
                        this@MainActivity,
                        Manifest.permission.ACCESS_COARSE_LOCATION
                    ) == PackageManager.PERMISSION_GRANTED

                if (fineGranted || coarseGranted) {

                    callback.invoke(origin, true, false)

                } else {

                    pendingGeoCallback = callback
                    pendingGeoOrigin = origin

                    locationPermissionLauncher.launch(
                        arrayOf(
                            Manifest.permission.ACCESS_FINE_LOCATION,
                            Manifest.permission.ACCESS_COARSE_LOCATION
                        )
                    )
                }
            }
        }
    }

    // =========================================================
    // TRUSTED ORIGIN
    // =========================================================

    private fun isTrustedOrigin(uri: Uri): Boolean {

        return uri.scheme == "https" &&
            uri.host == APP_ASSET_HOST
    }

    // =========================================================
    // EXTERNAL URL
    // =========================================================

    private fun openExternalUrl(url: String) {

        try {

            val uri = Uri.parse(url)

            val scheme = uri.scheme?.lowercase()

            if (
                scheme !in listOf(
                    "https",
                    "http",
                    "tel",
                    "mailto"
                )
            ) {
                return
            }

            if (
                scheme == "http" ||
                scheme == "https"
            ) {
                if (uri.host.isNullOrBlank()) return
            }

            val intent = Intent(
                Intent.ACTION_VIEW,
                uri
            )

            startActivity(intent)

        } catch (e: Exception) {

            showToast("Tidak dapat membuka tautan.")
        }
    }

    // =========================================================
    // BACK BUTTON
    // =========================================================

    private fun setupBackButton() {

        onBackPressedDispatcher.addCallback(
            this,
            object : OnBackPressedCallback(true) {

                override fun handleOnBackPressed() {

                    if (::webView.isInitialized && webView.canGoBack()) {

                        webView.goBack()

                    } else {

                        finish()
                    }
                }
            }
        )
    }

    // =========================================================
    // TOAST
    // =========================================================

    private fun showToast(message: String) {

        Toast.makeText(
            this,
            message,
            Toast.LENGTH_SHORT
        ).show()
    }

    // =========================================================
    // DESTROY
    // =========================================================

    override fun onDestroy() {

        fileUploadCallback?.onReceiveValue(null)
        fileUploadCallback = null

        pendingWebPermission?.deny()
        pendingWebPermission = null

        pendingGeoCallback?.invoke(
            pendingGeoOrigin ?: "",
            false,
            false
        )

        pendingGeoCallback = null
        pendingGeoOrigin = null

        if (::webView.isInitialized) {

            webView.stopLoading()
            webView.loadUrl("about:blank")

            webView.removeAllViews()
            webView.destroy()
        }

        super.onDestroy()
    }
}