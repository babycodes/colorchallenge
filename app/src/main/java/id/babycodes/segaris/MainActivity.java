package id.babycodes.segaris;

import android.app.AlertDialog;
import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.os.Bundle;
import android.text.InputFilter;
import android.text.InputType;
import android.view.Gravity;
import android.view.SoundEffectConstants;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import androidx.activity.ComponentActivity;
import androidx.activity.OnBackPressedCallback;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;
import java.util.Random;

public final class MainActivity extends ComponentActivity {
    private enum Page { SETUP, PLAY, PAUSE, RESULT }
    private static final int PAPER = 0xfff8f8ed, MINT = 0xffdce8d8, INK = LineBoard.INK, JADE = LineBoard.JADE;
    private static final int MATCH = -1, WRAP = -2;
    private final Random random = new Random();
    private final LegacyImport legacy = new LegacyImport();
    private Progress progress;
    private Page page = Page.SETUP;
    private boolean fullscreen = true;
    private LinearLayout content;
    private LineBoard board;
    private TextView counter, message;
    private Button undo, fullscreenButton;
    private int hint = -1;

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        WindowCompat.setDecorFitsSystemWindows(getWindow(), false);
        progress = new Progress(this);
        if (state != null) {
            fullscreen = state.getBoolean("fullscreen", true);
            if (progress.game != null) page = Page.valueOf(state.getString("page", "SETUP"));
            hint = state.getInt("hint", -1);
        }
        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override public void handleOnBackPressed() { leave(false); }
        });
        render();
    }

    @Override protected void onSaveInstanceState(Bundle state) {
        super.onSaveInstanceState(state);
        state.putString("page", page.name());
        state.putBoolean("fullscreen", fullscreen);
        state.putInt("hint", hint);
    }

    @Override protected void onDestroy() {
        legacy.close();
        super.onDestroy();
    }

    private void render() {
        ScrollView scroll = new ScrollView(this);
        scroll.setBackgroundColor(PAPER);
        scroll.setFillViewport(true);
        ViewCompat.setOnApplyWindowInsetsListener(scroll, (view, insets) -> {
            Insets bars = insets.getInsets(WindowInsetsCompat.Type.systemBars()
                | WindowInsetsCompat.Type.displayCutout() | WindowInsetsCompat.Type.ime());
            view.setPadding(bars.left, bars.top, bars.right, bars.bottom);
            return insets;
        });
        FrameLayout wrap = new FrameLayout(this);
        content = new LinearLayout(this) {
            @Override protected void onMeasure(int widthSpec, int heightSpec) {
                int width = Math.min(MeasureSpec.getSize(widthSpec), dp(500));
                super.onMeasure(MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY), heightSpec);
            }
        };
        content.setOrientation(LinearLayout.VERTICAL);
        wrap.addView(content, new FrameLayout.LayoutParams(MATCH, WRAP, Gravity.TOP | Gravity.CENTER_HORIZONTAL));
        content.setPadding(dp(18), dp(14), dp(18), dp(20));
        content.setFocusableInTouchMode(true);
        content.requestFocus();
        scroll.addView(wrap);
        setContentView(scroll);
        LinearLayout tools = new LinearLayout(this);
        tools.setGravity(Gravity.CENTER_VERTICAL);
        tools.addView(button("‹ Keluar", false, () -> leave(false)));
        tools.addView(new View(this), new LinearLayout.LayoutParams(0, 0, 1));
        fullscreenButton = button("", false, () -> {
            fullscreen = !fullscreen;
            if (!fullscreen && page == Page.PLAY) show(Page.PAUSE);
            else bars();
        });
        tools.addView(fullscreenButton);
        content.addView(tools);
        bars();
        switch (page) {
            case SETUP -> setup();
            case PLAY -> play();
            case PAUSE -> {
                add(title("Permainan dijeda"), 38);
                add(label("Level " + progress.game.level + " · Garismu tersimpan.", 17), 10);
                action("Lanjut bermain", true, () -> show(Page.PLAY));
                action("Pilih level", false, () -> show(Page.SETUP));
            }
            case RESULT -> result();
        }
    }

    private void bars() {
        var controller = WindowCompat.getInsetsController(getWindow(), getWindow().getDecorView());
        controller.setAppearanceLightStatusBars(true);
        controller.setAppearanceLightNavigationBars(true);
        controller.setSystemBarsBehavior(WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        if (fullscreen) controller.hide(WindowInsetsCompat.Type.systemBars());
        else controller.show(WindowInsetsCompat.Type.systemBars());
        fullscreenButton.setText(fullscreen ? "Perkecil layar" : "Layar penuh");
    }

    private void setup() {
        LinearLayout cover = column();
        cover.setPadding(dp(20), dp(21), dp(20), dp(20));
        cover.setBackground(shape(MINT, 24));
        TextView mark = label("● ━ ●", 27);
        mark.setTextColor(JADE);
        cover.addView(mark);
        cover.addView(title("Segaris"));
        cover.addView(label("Mulai di ▶ dan akhiri di ★. Hubungkan semua titik tepat sekali dengan ketukan atau geseran.", 17));
        add(cover, 20);
        add(label("Level petualangan", 19), 21);
        LineGame saved = progress.game;
        int initial = saved == null ? 1 : Math.min(LineGame.LEVELS, saved.level + (saved.complete() ? 1 : 0));
        EditText input = new EditText(this);
        input.setSingleLine();
        input.setInputType(InputType.TYPE_CLASS_NUMBER);
        input.setFilters(new InputFilter[]{new InputFilter.LengthFilter(5)});
        input.setText(String.valueOf(initial));
        input.setSelectAllOnFocus(true);
        input.setContentDescription("Nomor level");
        add(input, 6);
        add(label("Terbuka sampai level " + progress.unlocked + " dari 10.000. Setiap level ke-10 adalah tantangan bos.", 15), 7);
        action("Mainkan level", true, () -> {
            int level;
            try { level = Integer.parseInt(input.getText().toString()); }
            catch (NumberFormatException error) { level = 0; }
            if (level < 1 || level > progress.unlocked) {
                input.setError("Pilih level 1 sampai " + progress.unlocked);
                return;
            }
            ((android.view.inputmethod.InputMethodManager) getSystemService(INPUT_METHOD_SERVICE))
                .hideSoftInputFromWindow(input.getWindowToken(), 0);
            if (saved == null || level != saved.level) start(level);
            else show(saved.complete() ? Page.RESULT : Page.PLAY);
        });
        if (saved != null && !saved.complete()) {
            add(label("Tersimpan · Level " + saved.level + " · " + saved.path.size() + "/" + saved.solution.size() + " titik", 15), 10);
        }
        if (LegacyImport.available(this)) action("Pulihkan progres versi lama", false, this::importLegacy);
    }

    private void importLegacy() {
        Runnable read = () -> legacy.read(this, checkpoint -> {
            if (isFinishing() || page != Page.SETUP) return;
            if (progress.restore(checkpoint)) {
                progress.save();
                getSharedPreferences("segaris-native", Context.MODE_PRIVATE).edit().putBoolean("imported", true).apply();
                render();
                toast("Progres lama berhasil dipulihkan.");
            } else toast("Simpanan lama belum ditemukan.");
        });
        if (progress.game == null) read.run();
        else new AlertDialog.Builder(this).setTitle("Ganti progres saat ini?")
            .setMessage("Jika ditemukan, simpanan lama akan menggantikan progres Segaris saat ini.")
            .setNegativeButton("Batal", null).setPositiveButton("Pulihkan", (d, w) -> read.run()).show();
    }

    private void start(int level) {
        progress.game = new LineGame(level, random.nextInt() & 0xffffffffL);
        progress.save();
        show(Page.PLAY);
    }

    private void play() {
        LineGame game = progress.game;
        LinearLayout heading = new LinearLayout(this);
        heading.setGravity(Gravity.CENTER_VERTICAL);
        heading.addView(title("Level " + game.level), new LinearLayout.LayoutParams(0, WRAP, 1));
        heading.addView(button("Jeda", false, () -> show(Page.PAUSE)));
        add(heading, 16);
        counter = label("", 17);
        add(counter, 6);
        board = new LineBoard(this, game, id -> {
            if (page != Page.PLAY) return;
            if (game.step(id)) {
                hint = -1;
                progress.save();
                board.playSoundEffect(SoundEffectConstants.CLICK);
                if (game.complete()) { show(Page.RESULT); return; }
            }
            refresh();
        });
        board.setBackground(shape(MINT, 22));
        // Keep the entire grid reachable during a single drag, including in landscape.
        FrameLayout stage = new FrameLayout(this);
        int heightLimit = dp(Math.max(175, getResources().getConfiguration().screenHeightDp * 2 / 3));
        int maxWidth = heightLimit * game.cols / game.rows;
        stage.addView(board, new FrameLayout.LayoutParams(MATCH, WRAP, Gravity.CENTER_HORIZONTAL));
        board.limitWidth(maxWidth);
        add(stage, 14);
        message = label("", 16);
        add(message, 12);
        LinearLayout actions = new LinearLayout(this);
        undo = button("Mundur", false, () -> {
            game.undo();
            changed();
        });
        actions.addView(undo, new LinearLayout.LayoutParams(0, WRAP, 1));
        Button reset = button("Ulang", false, this::reset);
        LinearLayout.LayoutParams middle = new LinearLayout.LayoutParams(0, WRAP, 1);
        middle.setMargins(dp(4), 0, dp(4), 0);
        actions.addView(reset, middle);
        actions.addView(button("Petunjuk", true, this::giveHint), new LinearLayout.LayoutParams(0, WRAP, 1));
        add(actions, 14);
        action("Pilih level", false, () -> leave(true));
        refresh();
    }

    private void changed() {
        hint = -1;
        progress.save();
        refresh();
    }

    private void reset() {
        progress.game.path.clear();
        progress.game.message = "Mulai lagi dari ▶.";
        changed();
    }

    private void giveHint() {
        hint = progress.game.hint();
        if (hint >= 0) {
            progress.game.message = "Ikuti titik dengan lingkaran emas.";
            refresh();
        } else new AlertDialog.Builder(this).setTitle("Mulai jalur panduan?")
            .setMessage("Garis akan diulang dari ▶ untuk mengikuti petunjuk.")
            .setNegativeButton("Tetap mencoba", null).setPositiveButton("Mulai panduan", (d, w) -> {
                reset();
                giveHint();
            }).show();
    }

    private void refresh() {
        LineGame game = progress.game;
        counter.setText((game.boss() ? "♛ Bos   ·   " : "") + game.path.size() + " / " + game.solution.size() + " titik"
            + (game.gates.isEmpty() ? "" : "   ·   Gerbang 1–" + game.gates.size()));
        message.setText(game.message);
        undo.setEnabled(!game.path.isEmpty());
        board.refresh(hint);
    }

    private void result() {
        LineGame game = progress.game;
        add(label(game.boss() ? "♛ Bos ditaklukkan" : "★ Semua titik terhubung", 19), 36);
        add(title(game.level == LineGame.LEVELS ? "10.000 level selesai!" : "Level " + game.level + " selesai!"), 12);
        if (game.level < LineGame.LEVELS) action("Lanjut ke level " + (game.level + 1), true, () -> start(game.level + 1));
        action("Ulang level ini", false, () -> {
            progress.game = new LineGame(game.level, game.seed);
            progress.save();
            show(Page.PLAY);
        });
        action("Pilih level", false, () -> show(Page.SETUP));
    }

    private void leave(boolean chooseLevel) {
        Runnable go = () -> { if (chooseLevel) show(Page.SETUP); else finish(); };
        if (page != Page.PLAY && page != Page.PAUSE) { go.run(); return; }
        new AlertDialog.Builder(this).setTitle(chooseLevel ? "Kembali ke pilihan level?" : "Keluar dari Segaris?")
            .setMessage("Garis dan levelmu sudah tersimpan di perangkat ini.")
            .setNegativeButton("Lanjut bermain", null)
            .setPositiveButton(chooseLevel ? "Pilih level" : "Keluar", (d, w) -> go.run()).show();
    }

    private void show(Page next) {
        legacy.close();
        hint = -1;
        page = next;
        render();
    }

    private void toast(String text) { Toast.makeText(this, text, Toast.LENGTH_SHORT).show(); }
    private int dp(int value) { return Math.round(getResources().getDisplayMetrics().density * value); }
    private LinearLayout column() {
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        return layout;
    }
    private GradientDrawable shape(int color, int radius) {
        GradientDrawable background = new GradientDrawable();
        background.setColor(color);
        background.setCornerRadius(dp(radius));
        return background;
    }
    private TextView label(String text, int size) {
        TextView view = new TextView(this);
        view.setText(text);
        view.setTextColor(INK);
        view.setTextSize(size);
        return view;
    }
    private TextView title(String text) {
        TextView view = label(text, 34);
        view.setTypeface(Typeface.create("sans-serif-black", Typeface.BOLD));
        return view;
    }
    private Button button(String text, boolean primary, Runnable action) {
        Button b = new Button(this);
        b.setAllCaps(false);
        b.setText(text);
        b.setTextColor(primary ? PAPER : INK);
        b.setBackground(new RippleDrawable(ColorStateList.valueOf(0x33427867), shape(primary ? JADE : MINT, 18), null));
        b.setMinWidth(0);
        b.setMinimumWidth(0);
        b.setMinimumHeight(dp(48));
        b.setPadding(dp(9), dp(8), dp(9), dp(8));
        b.setOnClickListener(v -> action.run());
        return b;
    }
    private void add(View view, int gap) {
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(MATCH, WRAP);
        lp.topMargin = dp(gap);
        content.addView(view, lp);
    }
    private void action(String text, boolean primary, Runnable action) { add(button(text, primary, action), 10); }
}
