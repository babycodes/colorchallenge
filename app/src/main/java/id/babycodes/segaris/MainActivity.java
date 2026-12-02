package id.babycodes.segaris;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.graphics.Color;
import android.graphics.Insets;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;
import android.window.OnBackInvokedDispatcher;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.util.Collections;

public final class MainActivity extends Activity {
    private static final String ASSET_HOST = "appassets.androidplatform.net";
    private static final String START_URL = "https://" + ASSET_HOST + "/index.html";
    private static final int BACKGROUND = Color.rgb(224, 223, 208);

    private WebView webView;
    private boolean fullscreen = true;
    private boolean pageReady;

    @Override
    @SuppressLint("SetJavaScriptEnabled") // Required by the puzzle, with navigation restricted to bundled assets.
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        if (state != null) fullscreen = state.getBoolean("fullscreen", true);

        FrameLayout content = new FrameLayout(this);
        content.setBackgroundColor(BACKGROUND);
        if (Build.VERSION.SDK_INT >= 30) {
            getWindow().setDecorFitsSystemWindows(false);
            content.setOnApplyWindowInsetsListener((view, insets) -> {
                Insets padding = insets.getInsets(
                    WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout()
                    | WindowInsets.Type.ime()
                );
                view.setPadding(padding.left, padding.top, padding.right, padding.bottom);
                return WindowInsets.CONSUMED;
            });
        }

        webView = new WebView(this);
        webView.setBackgroundColor(BACKGROUND);
        WebSettings settings = webView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setTextZoom(100);
        webView.setWebViewClient(new WebViewClient() {
            @Override
            public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest request) {
                return readAsset(request.getUrl());
            }

            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                Uri url = request.getUrl();
                if (!request.isForMainFrame() || !local(url)) return true;
                String path = url.getPath();
                if ("/_native/exit".equals(path)) {
                    finish();
                } else if ("/_native/fullscreen".equals(path)) {
                    fullscreen = !fullscreen;
                    applyFullscreen();
                    syncFullscreen();
                } else if ("/index.html".equals(path)) {
                    return false;
                }
                return true;
            }

            @Override
            public void onPageFinished(WebView view, String url) {
                if (START_URL.equals(url)) {
                    pageReady = true;
                    syncFullscreen();
                }
            }
        });

        content.addView(webView, new FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT
        ));
        setContentView(content);
        applyFullscreen();
        if (Build.VERSION.SDK_INT >= 33) {
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
                OnBackInvokedDispatcher.PRIORITY_DEFAULT, this::handleBack
            );
        }
        webView.loadUrl(START_URL);
    }

    private static boolean local(Uri url) {
        return "https".equals(url.getScheme()) && ASSET_HOST.equals(url.getHost())
            && url.getPort() == -1 && url.getUserInfo() == null;
    }

    private WebResourceResponse readAsset(Uri url) {
        if (local(url) && url.getPath() != null) {
            String path = url.getPath();
            String mime = switch (path) {
                case "/index.html" -> "text/html";
                case "/styles.css" -> "text/css";
                case "/src/segaris.js", "/src/line-ui.js", "/src/line-save.js",
                     "/src/line-engine.js" -> "text/javascript";
                default -> null;
            };
            if (mime != null) {
                try {
                    return new WebResourceResponse(mime, "UTF-8", getAssets().open(path.substring(1)));
                } catch (IOException ignored) {
                    // All paths above are packaged in the APK.
                }
            }
        }
        return new WebResourceResponse("text/plain", "UTF-8", 404, "Not Found",
            Collections.emptyMap(), new ByteArrayInputStream(new byte[0]));
    }

    private void applyFullscreen() {
        if (Build.VERSION.SDK_INT >= 30) {
            WindowInsetsController controller = getWindow().getInsetsController();
            if (controller == null) return;
            int lightBars = WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS
                | WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS;
            controller.setSystemBarsAppearance(lightBars, lightBars);
            controller.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
            if (fullscreen) controller.hide(WindowInsets.Type.systemBars());
            else controller.show(WindowInsets.Type.systemBars());
        } else {
            int flags = View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR;
            if (Build.VERSION.SDK_INT >= 26) flags |= View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
            if (fullscreen) {
                flags |= View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                    | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY;
            }
            getWindow().getDecorView().setSystemUiVisibility(flags);
        }
    }

    private void syncFullscreen() {
        webView.evaluateJavascript("window.segaris?.setFullscreen(" + fullscreen + ")", null);
    }

    private void handleBack() {
        if (pageReady) webView.evaluateJavascript("window.segaris?.back()", null);
        else finish();
    }

    @Override
    @SuppressWarnings("deprecation")
    @SuppressLint("GestureBackNavigation") // API 33+ uses OnBackInvokedDispatcher above.
    public void onBackPressed() {
        if (Build.VERSION.SDK_INT < 33) handleBack();
        else super.onBackPressed();
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) applyFullscreen();
    }

    @Override
    protected void onSaveInstanceState(Bundle state) {
        state.putBoolean("fullscreen", fullscreen);
        super.onSaveInstanceState(state);
    }

    @Override
    protected void onPause() {
        if (pageReady) webView.evaluateJavascript("window.segaris?.save()", null);
        webView.onPause();
        super.onPause();
    }

    @Override
    protected void onResume() {
        super.onResume();
        webView.onResume();
    }

    @Override
    protected void onDestroy() {
        if (webView.getParent() instanceof FrameLayout parent) parent.removeView(webView);
        webView.destroy();
        super.onDestroy();
    }
}
