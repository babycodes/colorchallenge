package id.kromaklub;

import android.content.ComponentName;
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
            menu.findViewById(R.id.choose_cardboard_rider).performClick();
            assertEquals(new ComponentName(menu, RiderActivity.class),
                shadowOf(menu).getNextStartedActivity().getComponent());
            assertFalse(menu.isFinishing());
        } finally {
            screen.pause().stop().destroy();
        }
    }

}
