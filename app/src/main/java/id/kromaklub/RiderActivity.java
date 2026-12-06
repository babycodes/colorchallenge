package id.kromaklub;

import org.godotengine.godot.GodotActivity;
import java.util.ArrayList;
import java.util.List;

public final class RiderActivity extends GodotActivity {
    @Override public List<String> getCommandLine() {
        List<String> args = new ArrayList<>(super.getCommandLine());
        args.add("--main-pack");
        args.add("res://cardboard_rider.pck");
        args.add("--fullscreen");
        return args;
    }
}
