package cn.windfleet.island;

import android.app.Activity;
import android.os.Build;
import android.os.Bundle;
import android.view.*;
import android.widget.FrameLayout;
import java.io.IOException;

public final class MainActivity extends Activity {
    private Game game;
    private Stage stage;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        setVolumeControlStream(android.media.AudioManager.STREAM_MUSIC);
        if (Build.VERSION.SDK_INT >= 28) {
            WindowManager.LayoutParams p = getWindow().getAttributes();
            p.layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
            getWindow().setAttributes(p);
        }
        Fleet[] fleet;
        try {
            fleet = Fleet.read(getAssets().open("fleet.txt"));
        } catch (IOException e) {
            throw new IllegalStateException(e);
        }
        FrameLayout content = new FrameLayout(this);
        stage = new Stage(this, fleet);
        game = new Game(this, fleet, stage);
        content.addView(stage);
        content.addView(game);
        content.setOnApplyWindowInsetsListener((v, insets) -> {
            int l = 0, t = 0, r = 0, b = 0;
            if (Build.VERSION.SDK_INT >= 28 && insets.getDisplayCutout() != null) {
                DisplayCutout cut = insets.getDisplayCutout();
                l = cut.getSafeInsetLeft();
                t = cut.getSafeInsetTop();
                r = cut.getSafeInsetRight();
                b = cut.getSafeInsetBottom();
            }
            game.safe(l, t, r, b);
            return insets;
        });
        setContentView(content);
        // 窗口附着后再访问控制器，避免旧系统的 DecorView 尚未建立。
        immersive();
        if (Build.VERSION.SDK_INT >= 33)
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
                    android.window.OnBackInvokedDispatcher.PRIORITY_DEFAULT, this::back);
    }

    @SuppressWarnings("deprecation")
    private void immersive() {
        Window w = getWindow();
        if (Build.VERSION.SDK_INT >= 30) {
            w.setDecorFitsSystemWindows(false);
            WindowInsetsController bars = w.getInsetsController();
            if (bars != null) {
                bars.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
                bars.hide(WindowInsets.Type.systemBars());
            }
        } else
            w.getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                    | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                    | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                    | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN);
    }

    private void back() {
        if (game != null && !game.back())
            finish();
    }

    // API 33 起已在 onCreate 注册平台的 OnBackInvokedCallback，旧设备仍经此入口返回。
    @android.annotation.SuppressLint("GestureBackNavigation")
    @Override
    public void onBackPressed() {
        back();
    }

    @Override
    public void onWindowFocusChanged(boolean focus) {
        super.onWindowFocusChanged(focus);
        if (focus)
            immersive();
        if (game != null)
            game.focus(focus);
    }

    @Override
    protected void onPause() {
        game.suspend();
        stage.onPause();
        super.onPause();
    }

    @Override
    protected void onResume() {
        super.onResume();
        stage.onResume();
        game.resume();
        immersive();
    }

    @Override
    protected void onDestroy() {
        game.release();
        super.onDestroy();
    }

    @Override
    public boolean onKeyDown(int key, KeyEvent event) {
        if (game.key(key))
            return true;
        return super.onKeyDown(key, event);
    }
}
