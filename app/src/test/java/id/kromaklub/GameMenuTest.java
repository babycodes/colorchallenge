package id.kromaklub;

import android.content.ComponentName;
import android.webkit.WebView;
import android.widget.FrameLayout;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.Robolectric;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.annotation.Config;
import static org.junit.Assert.*;
import static org.robolectric.Shadows.shadowOf;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 33)
public class GameMenuTest {
    @Test public void launcherStartsOnlyTheChosenGame() {
        var screen = Robolectric.buildActivity(GameMenuActivity.class).setup();
        try {
            var menu = screen.get();
            var launcher = menu.getPackageManager().getLaunchIntentForPackage(menu.getPackageName());
            assertEquals(new ComponentName(menu, GameMenuActivity.class), launcher.getComponent());
            assertNull(shadowOf(menu).getNextStartedActivity());
            menu.findViewById(R.id.choose_color_challenge).performClick();
            assertEquals(new ComponentName(menu, MainActivity.class), shadowOf(menu).getNextStartedActivity().getComponent());
            menu.findViewById(R.id.choose_segaris).performClick();
            assertEquals(new ComponentName(menu, id.babycodes.segaris.MainActivity.class),
                shadowOf(menu).getNextStartedActivity().getComponent());
            assertFalse(menu.isFinishing());
        } finally {
            screen.pause().stop().destroy();
        }
    }

    @Test public void segarisLoadsItsOfflineEntryWithPersistentStorage() throws Exception {
        var screen = Robolectric.buildActivity(id.babycodes.segaris.MainActivity.class).setup();
        try {
            FrameLayout root = screen.get().findViewById(android.R.id.content);
            WebView game = (WebView) ((FrameLayout) root.getChildAt(0)).getChildAt(0);
            assertEquals("https://appassets.androidplatform.net/index.html", shadowOf(game).getLastLoadedUrl());
            assertTrue(game.getSettings().getDomStorageEnabled());
            for (String path : new String[] {"index.html", "styles.css", "src/segaris.js",
                    "src/line-engine.js", "src/line-save.js", "src/line-ui.js"}) {
                try (var asset = screen.get().getAssets().open(path)) {
                    assertTrue(path, asset.read() >= 0);
                }
            }
        } finally {
            screen.pause().stop().destroy();
        }
    }
}
