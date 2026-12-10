package com.ancestral.reifera;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.pm.ActivityInfo;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.location.Location;
import android.location.LocationListener;
import android.location.LocationManager;
import android.os.Build;
import android.os.Bundle;
import android.os.Looper;
import android.view.View;
import android.view.Window;
import android.view.WindowManager;
import android.webkit.GeolocationPermissions;
import android.webkit.JavascriptInterface;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

public class MainActivity extends Activity {
    private static final int REQ_LOCATION = 41;
    private WebView webView;
    private LocationManager locationManager;
    private LocationListener locationListener;
    // última posição entregue pelo Android (lida pelo jogo por AncestralNative.lastLocation())
    private volatile double lastLat = Double.NaN, lastLon = Double.NaN;
    // v487: tela cheia imersiva (sem barras). O jogo liga/desliga pela opção "Tela cheia imersiva".
    private volatile boolean immersiveOn = true;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        // Sempre em paisagem, já ao abrir o jogo.
        setRequestedOrientation(ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        // v487: modo imersivo (antes: só as 3 flags, aplicadas uma vez)
        applyImmersive();

        webView = new WebView(this);
        WebSettings s = webView.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setAllowFileAccess(true);
        // v489: as imagens e as músicas ficam em arquivos (assets/assets/img e assets/assets/*.mp3), fora do index.html.
        // Estas duas linhas deixam o jogo ler esses arquivos de dentro do APK como se fossem do mesmo lugar do index.html;
        // sem elas, o jogo não consegue ler os pixels das imagens (colisões, sombras, máscaras) e trava no início.
        s.setAllowFileAccessFromFileURLs(true);
        s.setAllowUniversalAccessFromFileURLs(true);
        s.setGeolocationEnabled(true);
        s.setCacheMode(WebSettings.LOAD_DEFAULT);
        webView.setLayerType(View.LAYER_TYPE_HARDWARE, null);
        webView.setWebViewClient(new WebViewClient());
        webView.setWebChromeClient(new WebChromeClient() {
            // O GPS do navegador (navigator.geolocation) só funciona se o app responder a este pedido.
            @Override
            public void onGeolocationPermissionsShowPrompt(String origin, GeolocationPermissions.Callback callback) {
                callback.invoke(origin, hasLocationPermission(), false);
            }
        });
        // Canal nativo: o jogo lê a posição do Android quando o GPS do WebView não responde.
        webView.addJavascriptInterface(new NativeBridge(), "AncestralNative");
        // v487: canal da tela cheia (o jogo chama AncestralAndroid.setImmersive(true/false)).
        webView.addJavascriptInterface(new ImmersiveBridge(), "AncestralAndroid");
        webView.setBackgroundColor(0xFF000000);
        setContentView(webView);

        // O jogo fica dentro do APK (assets): index.html e a pasta assets/ ao lado dele. Não depende de link.
        webView.loadUrl("file:///android_asset/index.html");

        if (hasLocationPermission()) startNativeLocation();
        else if (Build.VERSION.SDK_INT >= 23) requestPermissions(new String[]{Manifest.permission.ACCESS_COARSE_LOCATION}, REQ_LOCATION);
    }

    private boolean hasLocationPermission() {
        if (Build.VERSION.SDK_INT < 23) return true;
        return checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED;
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode == REQ_LOCATION && grantResults.length > 0
                && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
            startNativeLocation();
        }
        // Se o jogador negar, o jogo segue normal e o clima fica offline (sem local padrão).
    }

    private void startNativeLocation() {
        try {
            locationManager = (LocationManager) getSystemService(Context.LOCATION_SERVICE);
            if (locationManager == null) return;
            // 1) posição já conhecida pelo aparelho (instantânea)
            Location best = null;
            for (String p : new String[]{LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER, LocationManager.PASSIVE_PROVIDER}) {
                try {
                    Location l = locationManager.getLastKnownLocation(p);
                    if (l != null && (best == null || l.getTime() > best.getTime())) best = l;
                } catch (Exception ignored) { }
            }
            if (best != null) deliver(best.getLatitude(), best.getLongitude());
            // 2) uma posição nova; desliga depois da primeira, para não gastar bateria
            String provider = locationManager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
                    ? LocationManager.NETWORK_PROVIDER : LocationManager.GPS_PROVIDER;
            if (!locationManager.isProviderEnabled(provider)) return;
            locationListener = new LocationListener() {
                @Override public void onLocationChanged(Location l) {
                    deliver(l.getLatitude(), l.getLongitude());
                    stopNativeLocation();
                }
                @Override public void onStatusChanged(String p, int status, Bundle extras) { }
                @Override public void onProviderEnabled(String p) { }
                @Override public void onProviderDisabled(String p) { }
            };
            locationManager.requestLocationUpdates(provider, 0L, 0f, locationListener, Looper.getMainLooper());
        } catch (SecurityException ignored) {
        } catch (Exception ignored) { }
    }

    private void stopNativeLocation() {
        try {
            if (locationManager != null && locationListener != null) locationManager.removeUpdates(locationListener);
        } catch (Exception ignored) { }
        locationListener = null;
    }

    private void deliver(final double lat, final double lon) {
        lastLat = lat;
        lastLon = lon;
        if (webView == null) return;
        webView.post(new Runnable() {
            @Override public void run() {
                if (webView != null) webView.evaluateJavascript(
                        "window.onNativeLocation&&window.onNativeLocation(" + lat + "," + lon + ")", null);
            }
        });
    }

    private class NativeBridge {
        @JavascriptInterface
        public String lastLocation() {
            double la = lastLat, lo = lastLon;
            if (Double.isNaN(la) || Double.isNaN(lo)) return "";
            return la + "," + lo;
        }
    }

    // ===== v487: tela cheia imersiva =====

    private class ImmersiveBridge {
        @JavascriptInterface
        public void setImmersive(final boolean on) {
            immersiveOn = on;
            runOnUiThread(new Runnable() {
                @Override public void run() { applyImmersive(); }
            });
        }

        @JavascriptInterface
        public boolean isImmersive() { return immersiveOn; }
    }

    private void applyImmersive() {
        Window w = getWindow();
        // Usa também a área do entalhe/câmera da tela (Android 9+).
        if (Build.VERSION.SDK_INT >= 28) {
            WindowManager.LayoutParams lp = w.getAttributes();
            lp.layoutInDisplayCutoutMode = immersiveOn
                    ? WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                    : WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_DEFAULT;
            w.setAttributes(lp);
        }
        View decor = w.getDecorView();
        if (immersiveOn) {
            // Esconde status e navegação; um deslize na borda mostra as barras por instantes
            // e elas somem sozinhas de novo.
            decor.setSystemUiVisibility(
                    View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                  | View.SYSTEM_UI_FLAG_FULLSCREEN
                  | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                  | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                  | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                  | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN);
            w.addFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN);
        } else {
            decor.setSystemUiVisibility(View.SYSTEM_UI_FLAG_LAYOUT_STABLE);
            w.clearFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN);
        }
    }

    // O Android às vezes devolve as barras (ao voltar de outro app, notificação, teclado).
    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) applyImmersive();
    }

    // Girar a tela NÃO recarrega o jogo: o WebView continua rodando como está.
    @Override
    public void onConfigurationChanged(Configuration newConfig) {
        super.onConfigurationChanged(newConfig);
    }

    @Override
    public void onBackPressed() {
        if (webView != null && webView.canGoBack()) webView.goBack();
        else super.onBackPressed();
    }

    @Override
    protected void onPause() { super.onPause(); if (webView != null) webView.onPause(); }

    @Override
    protected void onResume() {
        super.onResume();
        if (webView != null) webView.onResume();
        applyImmersive();
    }

    @Override
    protected void onDestroy() {
        stopNativeLocation();
        if (webView != null) { webView.destroy(); webView = null; }
        super.onDestroy();
    }
}
