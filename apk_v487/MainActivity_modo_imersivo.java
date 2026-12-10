/*
 * Ancestral: Rei Fera — v487 — modo imersivo (tela cheia) no APK
 *
 * O index.html da v487 já tem a opção "Tela cheia imersiva" em Configurações.
 * No navegador ela funciona sozinha. Dentro do APK (WebView), o Android só esconde
 * as barras de status e de navegação se o próprio aplicativo pedir. Este trecho faz isso
 * e liga o interruptor do jogo ao aplicativo pelo nome "AncestralAndroid".
 *
 * COMO USAR na sua MainActivity (a que cria o WebView e abre assets/index.html):
 *
 * 1) Imports (no topo do arquivo, junto dos outros):
 *      import android.os.Build;
 *      import android.view.View;
 *      import android.view.Window;
 *      import android.view.WindowManager;
 *      import android.webkit.JavascriptInterface;
 *
 * 2) Em onCreate, ANTES do webView.loadUrl(...):
 *      webView.getSettings().setJavaScriptEnabled(true);   // provavelmente já existe
 *      webView.addJavascriptInterface(new ImmersiveBridge(), "AncestralAndroid");
 *      applyImmersive();
 *
 * 3) Cole o bloco abaixo (campo, classe e métodos) dentro da classe MainActivity.
 *
 * 4) No AndroidManifest.xml, na <activity> do jogo (opcional, mas recomendado):
 *      android:screenOrientation="sensorLandscape"
 *      android:configChanges="orientation|screenSize|screenLayout|keyboardHidden"
 *    O configChanges evita que o Android recarregue o jogo quando a tela gira
 *    ou quando as barras aparecem e somem.
 */

    // ===== início do bloco para colar dentro da MainActivity =====

    private volatile boolean immersiveOn = true;   // o jogo corrige isso ao abrir, conforme a opção salva

    public class ImmersiveBridge {
        @JavascriptInterface
        public void setImmersive(final boolean on) {
            immersiveOn = on;
            runOnUiThread(new Runnable() {
                public void run() { applyImmersive(); }
            });
        }

        @JavascriptInterface
        public boolean isImmersive() { return immersiveOn; }
    }

    private void applyImmersive() {
        Window w = getWindow();

        // Usa também a área do entalhe/câmera da tela (Android 9+). Se o AIDE reclamar
        // deste trecho (SDK antigo), pode apagar só este if: o resto funciona sem ele.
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
            // e elas somem sozinhas de novo (modo imersivo "sticky").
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

    // ===== fim do bloco =====
