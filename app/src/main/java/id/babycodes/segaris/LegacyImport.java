package id.babycodes.segaris;

import android.annotation.SuppressLint;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import org.json.JSONTokener;
import org.json.JSONException;
import java.io.File;

/** One-time, user-initiated reader for the old appassets origin. Never loads the game. */
final class LegacyImport {
    interface Result { void done(String checkpoint); }
    private final Handler main = new Handler(Looper.getMainLooper());
    private WebView reader;

    static boolean available(Context context) {
        return new File(context.getApplicationInfo().dataDir, "app_webview").isDirectory()
            && !context.getSharedPreferences("segaris-native", Context.MODE_PRIVATE).getBoolean("imported", false);
    }

    @SuppressLint("SetJavaScriptEnabled")
    void read(Context context, Result result) {
        close();
        try {
            reader = new WebView(context);
            reader.getSettings().setBlockNetworkLoads(true);
            reader.getSettings().setAllowFileAccess(false);
            reader.getSettings().setAllowContentAccess(false);
            reader.getSettings().setDomStorageEnabled(true);
            reader.getSettings().setJavaScriptEnabled(true);
            reader.setWebViewClient(new WebViewClient() {
                @Override public void onPageFinished(WebView view, String url) {
                    if (view != reader) return;
                    view.evaluateJavascript("localStorage.getItem('papayu-one-line-v1')", raw -> {
                        if (view != reader) return;
                        String checkpoint = null;
                        try {
                            Object value = new JSONTokener(raw == null ? "null" : raw).nextValue();
                            if (value instanceof String text) checkpoint = text;
                        } catch (JSONException ignored) { }
                        finish(result, checkpoint);
                    });
                }
            });
            main.postDelayed(() -> finish(result, null), 5000);
            reader.loadDataWithBaseURL("https://appassets.androidplatform.net/index.html",
                "<html></html>", "text/html", "UTF-8", null);
        } catch (RuntimeException error) {
            close();
            result.done(null);
        }
    }

    private void finish(Result result, String value) {
        close();
        result.done(value);
    }

    void close() {
        main.removeCallbacksAndMessages(null);
        if (reader != null) {
            WebView old = reader;
            reader = null;
            old.destroy();
        }
    }
}
