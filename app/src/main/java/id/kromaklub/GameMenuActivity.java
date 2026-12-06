package id.kromaklub;

import android.content.Intent;
import android.content.res.ColorStateList;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import androidx.activity.ComponentActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;

public final class GameMenuActivity extends ComponentActivity {
    private static final int INK = 0xFF14131B;
    private static final int PAPER = 0xFFFFFAEF;
    private static final int MATCH = ViewGroup.LayoutParams.MATCH_PARENT;
    private static final int WRAP = ViewGroup.LayoutParams.WRAP_CONTENT;

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        WindowCompat.setDecorFitsSystemWindows(getWindow(), false);
        ScrollView scroll = new ScrollView(this);
        scroll.setBackgroundColor(INK);
        scroll.setFillViewport(true);
        ViewCompat.setOnApplyWindowInsetsListener(scroll, (view, windowInsets) -> {
            Insets bars = windowInsets.getInsets(WindowInsetsCompat.Type.systemBars()
                | WindowInsetsCompat.Type.displayCutout());
            view.setPadding(bars.left, bars.top, bars.right, bars.bottom);
            return windowInsets;
        });

        LinearLayout games = new LinearLayout(this);
        games.setOrientation(LinearLayout.VERTICAL);
        games.setGravity(Gravity.CENTER_VERTICAL);
        games.setPadding(dp(20), dp(24), dp(20), dp(24));
        games.addView(text("Super Game", 46, PAPER, true));
        games.addView(text("Pilih permainan", 18, 0xFFD7D0DE, false));

        View color = gameCard("Color Challenge", "Berburu warna bersama 2–4 pemain.",
            0xFFD4C0FF, new StickerView(this));
        color.setId(R.id.choose_color_challenge);
        color.setOnClickListener(view -> startActivity(new Intent(this, MainActivity.class)));
        addGame(games, color);

        ImageView dots = new ImageView(this);
        dots.setImageResource(R.drawable.ic_segaris);
        View line = gameCard("Segaris", "Hubungkan semua titik dalam satu garis.", 0xFFDAE7DB, dots);
        line.setId(R.id.choose_segaris);
        line.setOnClickListener(view -> startActivity(new Intent(this, id.babycodes.segaris.MainActivity.class)));
        addGame(games, line);
        ImageView riderIcon = new ImageView(this);
        riderIcon.setImageResource(R.drawable.cardboard_rider);
        View rider = gameCard("Cardboard Rider", "Lompati rintangan dan jelajahi 1.000 level.",
            0xFFF3D593, riderIcon);
        rider.setId(R.id.choose_cardboard_rider);
        rider.setOnClickListener(view -> startActivity(new Intent(this, RiderActivity.class)));
        addGame(games, rider);

        scroll.addView(games);
        setContentView(scroll);
    }

    private View gameCard(String title, String description, int color, View icon) {
        LinearLayout card = new LinearLayout(this);
        card.setGravity(Gravity.CENTER_VERTICAL);
        card.setPadding(dp(16), dp(20), dp(10), dp(20));
        card.setMinimumHeight(dp(145));
        GradientDrawable shape = new GradientDrawable();
        shape.setColor(color);
        shape.setCornerRadius(dp(24));
        card.setBackground(new RippleDrawable(ColorStateList.valueOf(0x332C2440), shape, null));
        card.setFocusable(true);
        card.setContentDescription(title + ". " + description);
        LinearLayout labels = new LinearLayout(this);
        labels.setOrientation(LinearLayout.VERTICAL);
        labels.addView(text(title, 28, INK, true));
        TextView detail = text(description, 16, INK, false);
        detail.setPadding(0, dp(8), 0, 0);
        labels.addView(detail);
        card.addView(labels, new LinearLayout.LayoutParams(0, WRAP, 1));
        icon.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO);
        card.addView(icon, new LinearLayout.LayoutParams(dp(82), dp(82)));
        return card;
    }

    private void addGame(LinearLayout parent, View card) {
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(MATCH, WRAP);
        params.topMargin = dp(16);
        parent.addView(card, params);
    }

    private TextView text(String value, int size, int color, boolean bold) {
        TextView label = new TextView(this);
        label.setText(value);
        label.setTextSize(size);
        label.setTextColor(color);
        if (bold) label.setTypeface(Typeface.create("sans-serif-black", Typeface.BOLD));
        return label;
    }

    private int dp(int value) {
        return Math.round(getResources().getDisplayMetrics().density * value);
    }
}
