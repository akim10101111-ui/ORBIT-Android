package com.taskora.marketplace
import android.app.Activity
import android.os.Bundle
import android.view.View
import android.webkit.WebView
import android.webkit.WebViewClient
import android.webkit.WebChromeClient
class MainActivity : Activity() {
 private lateinit var web: WebView
 @Suppress("DEPRECATION") override fun onCreate(savedInstanceState: Bundle?) { super.onCreate(savedInstanceState); window.statusBarColor=android.graphics.Color.rgb(245,247,244); window.navigationBarColor=android.graphics.Color.WHITE; window.decorView.systemUiVisibility=View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR or View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR; web=WebView(this); web.setBackgroundColor(android.graphics.Color.WHITE); web.webViewClient=WebViewClient(); web.webChromeClient=WebChromeClient(); web.settings.javaScriptEnabled=true; web.settings.domStorageEnabled=true; web.loadUrl("file:///android_asset/www/index.html"); setContentView(web) }
 @Deprecated("Deprecated in Java") override fun onBackPressed(){ if(::web.isInitialized && web.canGoBack()) web.goBack() else super.onBackPressed() }
}
