package id.babycodes.segaris;

import android.app.Activity;
import android.view.View;
import android.view.MotionEvent;
import android.widget.FrameLayout;
import android.widget.TextView;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.Robolectric;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.annotation.Config;
import java.util.ArrayList;
import static org.junit.Assert.*;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 33)
public class NativePlayTest {
    @Test public void resumesLegacyPathAndCompletesLevelUsingNativeDots() {
        var screen = Robolectric.buildActivity(MainActivity.class).setup();
        var p = new Progress(screen.get());
        String checkpoint = "{\"version\":1,\"level\":1,\"unlocked\":1,\"seed\":0,\"path\":[5,4]}";
        assertTrue(p.restore(checkpoint));
        assertFalse(p.restore(checkpoint.replace("[5,4]", "[5,4,5]")));
        p.save();
        screen.recreate();
        control(screen.get(), "Mainkan level").performClick();
        control(screen.get(), "Petunjuk").performClick();
        for (int id : new int[]{2,0,1,3}) {
            View dot = screen.get().getWindow().getDecorView().findViewWithTag(id);
            assertNotNull(dot);
            dot.performClick();
        }
        assertNotNull(control(screen.get(), "Level 1 selesai!"));
        assertEquals(2, new Progress(screen.get()).unlocked);
        control(screen.get(), "Lanjut ke level 2").performClick();
        control(screen.get(), "Jeda").performClick();
        screen.recreate();
        control(screen.get(), "Lanjut bermain").performClick();
        assertNotNull(control(screen.get(), "Level 2"));
        screen.pause().stop().destroy();
    }

    @Test public void draggingThroughNeighborAndBackUndoesOneStep() {
        var screen = Robolectric.buildActivity(MainActivity.class).setup();
        LineGame game = new LineGame(1, 0); // 2 columns, 3 rows. Start at cell 5.
        FrameLayout parent = new FrameLayout(screen.get());
        LineBoard board = new LineBoard(screen.get(), game, game::step);
        parent.addView(board);
        board.measure(View.MeasureSpec.makeMeasureSpec(200, View.MeasureSpec.EXACTLY), 0);
        board.layout(0, 0, 200, 300);
        touch(board, MotionEvent.ACTION_DOWN, 150, 250);
        touch(board, MotionEvent.ACTION_MOVE, 50, 250);
        assertEquals(2, game.path.size());
        touch(board, MotionEvent.ACTION_MOVE, 150, 250);
        touch(board, MotionEvent.ACTION_UP, 150, 250);
        assertEquals(1, game.path.size());
        assertEquals(5, game.head());
        screen.pause().stop().destroy();
    }

    private void touch(LineBoard board, int action, float x, float y) {
        MotionEvent event = MotionEvent.obtain(0, 0, action, x, y, 0);
        try { board.dispatchTouchEvent(event); } finally { event.recycle(); }
    }

    private View control(Activity activity, String text) {
        ArrayList<View> matches = new ArrayList<>();
        activity.getWindow().getDecorView().findViewsWithText(matches, text, View.FIND_VIEWS_WITH_TEXT);
        for (View view : matches) if (view instanceof TextView t && text.contentEquals(t.getText())) return view;
        throw new AssertionError("Control missing: " + text);
    }
}
