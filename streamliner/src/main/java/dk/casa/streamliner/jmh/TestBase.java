package dk.casa.streamliner.jmh;

import org.openjdk.jmh.annotations.Scope;
import org.openjdk.jmh.annotations.State;

@State(Scope.Thread)
public abstract class TestBase {

	public static int[] NN = array();

    private static int[] array() {
        String env = System.getenv("NUMBERS");
        if (env == null || env.isEmpty()) {
            env = "1";
        }
        int len = Integer.parseInt(env) * 1_000_000;
		int[] array = new int[len];
		for (int i = 0; i < array.length; i++) {
			array[i] = i % 10;
		}
		return array;
    }
}
