package id.babycodes.segaris;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

final class LineGame {
    static final int LEVELS = 10000;
    final int level, cols, rows;
    final long seed;
    final List<Integer> solution;
    final List<Integer> gates = new ArrayList<>();
    final List<Integer> path = new ArrayList<>();
    String message = "Mulai dari ▶, lalu hubungkan semua titik.";

    // Match the original 32-bit generator so a stored (level, seed) recreates the exact board.
    private static final class Generator {
        int state;
        Generator(int state) { this.state = state; }
        double next() {
            state += 0x6d2b79f5;
            int t = (state ^ (state >>> 15)) * (1 | state);
            t ^= t + (t ^ (t >>> 7)) * (61 | t);
            return ((t ^ (t >>> 14)) & 0xffffffffL) / 4294967296.0;
        }
    }

    LineGame(int level, long seed) {
        if (level < 1 || level > LEVELS || seed < 0 || seed > 0xffffffffL)
            throw new IllegalArgumentException("Invalid board");
        this.level = level;
        this.seed = seed;
        int tier = level >= 100 ? 4 : level >= 60 ? 3 : level >= 30 ? 2 : level >= 10 ? 1 : 0;
        int width = Math.min(6, 3 + tier);
        int height = 3 + tier;
        Generator random = new Generator((int) seed ^ level * 0x9e3779b1);
        ArrayList<Integer> walk = new ArrayList<>();
        for (int y = 0; y < height; y++)
            for (int x = 0; x < width; x++)
                walk.add(y * width + (y % 2 == 0 ? x : width - 1 - x));
        int[] choices = new int[4];
        for (int i = 0; i < width * height * 24; i++) {
            if (random.next() < .5) Collections.reverse(walk);
            int count = 0;
            for (int k = 2; k < walk.size(); k++)
                if (adjacent(walk.get(0), walk.get(k), width)) choices[count++] = k;
            if (count > 0) Collections.reverse(walk.subList(0, choices[(int) (random.next() * count)]));
        }

        double ratio = boss() ? 1 : Math.min(.97, .66 + (level % 10) * .025 + tier * .025);
        int count = Math.max(5, (int) (width * height * ratio));
        int offset = (int) (random.next() * (walk.size() - count + 1));
        List<Integer> selected = walk.subList(offset, offset + count);
        if (random.next() < .5) Collections.reverse(selected);
        int left = width, top = height, right = 0, bottom = 0;
        for (int id : selected) {
            left = Math.min(left, id % width);
            right = Math.max(right, id % width);
            top = Math.min(top, id / width);
            bottom = Math.max(bottom, id / width);
        }
        cols = right - left + 1;
        rows = bottom - top + 1;
        solution = new ArrayList<>(count);
        for (int id : selected) solution.add((id / width - top) * cols + id % width - left);
        int gateCount = boss() ? 2 + tier : Math.min(4, level / 100);
        for (int i = 1; i <= gateCount; i++) gates.add(solution.get(i * (count - 1) / (gateCount + 1)));
    }

    static boolean adjacent(int a, int b, int width) {
        return Math.abs(a % width - b % width) + Math.abs(a / width - b / width) == 1;
    }

    boolean boss() { return level % 10 == 0; }
    boolean complete() { return path.size() == solution.size(); }
    int start() { return solution.get(0); }
    int end() { return solution.get(solution.size() - 1); }
    int head() { return path.isEmpty() ? -1 : path.get(path.size() - 1); }

    boolean step(int id) {
        if (complete() || !solution.contains(id)) return false;
        if (path.size() > 1 && path.get(path.size() - 2) == id) {
            undo();
            return true;
        }
        if (path.isEmpty() && id != start()) {
            message = "Mulai dari titik ▶.";
            return false;
        }
        if (path.contains(id) || (!path.isEmpty() && !adjacent(head(), id, cols))) {
            message = "Pilih titik kosong yang bersebelahan dengan ujung garis.";
            return false;
        }
        if (gates.contains(id)) {
            for (int gate : gates) {
                if (gate == id) break;
                if (!path.contains(gate)) {
                    message = "Lewati gerbang " + (gates.indexOf(gate) + 1) + " dahulu.";
                    return false;
                }
            }
        }
        if (id == end() && path.size() != solution.size() - 1) {
            message = "Simpan ★ untuk langkah terakhir.";
            return false;
        }
        path.add(id);
        message = "Geser atau ketuk titik berikutnya.";
        return true;
    }

    void undo() {
        if (!path.isEmpty()) path.remove(path.size() - 1);
        message = "Coba arah lain.";
    }

    int hint() {
        if (complete() || !solution.subList(0, path.size()).equals(path)) return -1;
        return solution.get(path.size());
    }
}
