package id.babycodes.segaris;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Typeface;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

final class LineBoard extends ViewGroup {
    interface Move { void select(int cell); }
    static final int JADE = 0xff276859, INK = 0xff203a34, GOLD = 0xffad7031;
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final LineGame game;
    private final Move move;
    private int hint = -1, lastHit = -1, pointer = -1;
    private float previousX, previousY;
    private int maxWidth = Integer.MAX_VALUE;

    LineBoard(Context context, LineGame game, Move move) {
        super(context);
        this.game = game;
        this.move = move;
        setWillNotDraw(false);
        for (int id = 0; id < game.rows * game.cols; id++) {
            if (!game.solution.contains(id)) continue;
            int cell = id;
            int gate = game.gates.indexOf(id);
            String mark = id == game.start() ? "▶" : id == game.end() ? "★" : gate >= 0 ? String.valueOf(gate + 1) : "";
            TextView dot = new TextView(context);
            dot.setTag(id);
            dot.setGravity(Gravity.CENTER);
            dot.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
            dot.setText(mark);
            dot.setContentDescription((mark.isEmpty() ? "Titik" : mark) + ", baris " + (id / game.cols + 1)
                + ", kolom " + (id % game.cols + 1));
            dot.setFocusable(true);
            dot.setOnClickListener(view -> move.select(cell));
            addView(dot);
        }
        refresh(-1);
    }

    void refresh(int nextHint) {
        hint = nextHint;
        for (int i = 0; i < getChildCount(); i++) {
            TextView dot = (TextView) getChildAt(i);
            int id = (int) dot.getTag();
            boolean used = game.path.contains(id);
            dot.setSelected(used);
            dot.setTextColor(used ? 0xfffcfff6 : INK);
        }
        invalidate();
    }

    void limitWidth(int pixels) { maxWidth = pixels; }

    @Override protected void onMeasure(int widthSpec, int heightSpec) {
        int width = Math.min(maxWidth, MeasureSpec.getSize(widthSpec));
        int height = width * game.rows / game.cols;
        setMeasuredDimension(width, height);
        int cell = MeasureSpec.makeMeasureSpec(width / game.cols, MeasureSpec.EXACTLY);
        for (int i = 0; i < getChildCount(); i++) getChildAt(i).measure(cell, cell);
    }

    @Override protected void onLayout(boolean changed, int l, int t, int r, int b) {
        for (int i = 0; i < getChildCount(); i++) {
            View dot = getChildAt(i);
            int id = (int) dot.getTag(), x = id % game.cols, y = id / game.cols;
            dot.layout(x * getWidth() / game.cols, y * getHeight() / game.rows,
                (x + 1) * getWidth() / game.cols, (y + 1) * getHeight() / game.rows);
        }
    }

    private float x(int id) { return (id % game.cols + .5f) * getWidth() / game.cols; }
    private float y(int id) { return (id / game.cols + .5f) * getHeight() / game.rows; }

    @Override protected void onDraw(Canvas c) {
        float cell = (float) getWidth() / game.cols;
        paint.setStrokeCap(Paint.Cap.ROUND);
        paint.setColor(0xffc4d4c8);
        paint.setStrokeWidth(cell * .045f);
        for (int id : game.solution) {
            for (int direction = 0; direction < 2; direction++) {
                int neighbor = id + (direction == 0 ? 1 : game.cols);
                if (LineGame.adjacent(id, neighbor, game.cols) && game.solution.contains(neighbor))
                    c.drawLine(x(id), y(id), x(neighbor), y(neighbor), paint);
            }
        }
        paint.setColor(JADE);
        paint.setStrokeWidth(cell * .12f);
        for (int i = 1; i < game.path.size(); i++) {
            int a = game.path.get(i - 1), b = game.path.get(i);
            c.drawLine(x(a), y(a), x(b), y(b), paint);
        }
        for (int id : game.solution) {
            boolean visited = game.path.contains(id);
            if (id == hint || id == game.head()) {
                paint.setColor(id == hint ? GOLD : 0xff8cc3ae);
                c.drawCircle(x(id), y(id), cell * .35f, paint);
            }
            paint.setColor(INK);
            c.drawCircle(x(id), y(id), cell * .26f, paint);
            paint.setColor(visited ? JADE : game.gates.contains(id) ? 0xffffd99b : 0xfff9fcf5);
            c.drawCircle(x(id), y(id), cell * .23f, paint);
        }
    }

    @Override public boolean onInterceptTouchEvent(MotionEvent event) { return true; }

    @Override public boolean onTouchEvent(MotionEvent event) {
        switch (event.getActionMasked()) {
            case MotionEvent.ACTION_DOWN -> {
                pointer = event.getPointerId(0);
                previousX = event.getX();
                previousY = event.getY();
                lastHit = -1;
                getParent().requestDisallowInterceptTouchEvent(true);
                sample(previousX, previousY);
            }
            case MotionEvent.ACTION_MOVE -> {
                int index = event.findPointerIndex(pointer);
                if (index < 0) return true;
                for (int i = 0; i < event.getHistorySize(); i++)
                    trace(event.getHistoricalX(index, i), event.getHistoricalY(index, i));
                trace(event.getX(index), event.getY(index));
            }
            case MotionEvent.ACTION_UP -> {
                trace(event.getX(), event.getY());
                performClick();
                endGesture();
            }
            case MotionEvent.ACTION_CANCEL -> endGesture();
            case MotionEvent.ACTION_POINTER_UP -> {
                if (event.getPointerId(event.getActionIndex()) == pointer) endGesture();
            }
        }
        return true;
    }

    @Override public boolean performClick() { return super.performClick(); }

    private void endGesture() {
        pointer = -1;
        if (getParent() != null) getParent().requestDisallowInterceptTouchEvent(false);
    }

    private void trace(float toX, float toY) {
        if (pointer == -1 || getWidth() == 0) return;
        int samples = Math.min(120, Math.max(1, (int) Math.ceil(Math.hypot(toX - previousX, toY - previousY)
            / (getWidth() / (game.cols * 5f)))));
        for (int i = 1; i <= samples; i++) {
            sample(previousX + (toX - previousX) * i / samples, previousY + (toY - previousY) * i / samples);
        }
        previousX = toX;
        previousY = toY;
    }

    private void sample(float px, float py) {
        float cx = px * game.cols / getWidth(), cy = py * game.rows / getHeight();
        int col = (int) Math.floor(cx), row = (int) Math.floor(cy);
        if (col < 0 || col >= game.cols || row < 0 || row >= game.rows
            || Math.hypot(cx - col - .5, cy - row - .5) > .42) return;
        int id = row * game.cols + col;
        if (id == lastHit || !game.solution.contains(id)) return;
        lastHit = id;
        if (!game.complete()) move.select(id);
    }
}
