package id.babycodes.segaris;

import android.content.Context;
import android.content.SharedPreferences;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

final class Progress {
    private final SharedPreferences prefs;
    int unlocked = 1;
    LineGame game;

    Progress(Context context) {
        prefs = context.getSharedPreferences("segaris-native", Context.MODE_PRIVATE);
        restore(prefs.getString("checkpoint", ""));
    }

    boolean restore(String json) {
        if (json == null || json.isEmpty() || json.length() > 8192) return false;
        try {
            JSONObject data = new JSONObject(json);
            int max = (int) integer(data.get("unlocked"), 1, LineGame.LEVELS);
            int level = (int) integer(data.get("level"), 1, max);
            integer(data.get("version"), 1, 1);
            LineGame candidate = new LineGame(level, integer(data.get("seed"), 0, 0xffffffffL));
            JSONArray path = data.getJSONArray("path");
            if (path.length() > candidate.solution.size()) return false;
            for (int i = 0; i < path.length(); i++) {
                int cell = (int) integer(path.get(i), 0, candidate.cols * candidate.rows - 1);
                if (!candidate.step(cell) || candidate.path.size() != i + 1) return false;
            }
            game = candidate;
            unlocked = max;
            return true;
        } catch (JSONException | IllegalArgumentException error) {
            return false;
        }
    }

    private static long integer(Object value, long min, long max) throws JSONException {
        if (value instanceof Number n) {
            long number = n.longValue();
            if (n.doubleValue() == number && number >= min && number <= max) return number;
        }
        throw new JSONException("Invalid checkpoint number");
    }

    void save() {
        if (game == null) return;
        unlocked = Math.max(unlocked, Math.min(LineGame.LEVELS, game.level + (game.complete() ? 1 : 0)));
        try {
            JSONObject json = new JSONObject().put("version", 1).put("unlocked", unlocked)
                .put("level", game.level).put("seed", game.seed).put("path", new JSONArray(game.path));
            prefs.edit().putString("checkpoint", json.toString()).apply();
        } catch (JSONException error) {
            throw new IllegalStateException(error);
        }
    }
}
