package cn.windfleet.island;

import static org.junit.Assert.*;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.*;
import org.junit.Test;

public final class SoundPlanTest {
    private static final File ASSETS = new File("src/main/assets");

    private static Set<String> oggs(String folder) {
        Set<String> names = new TreeSet<>();
        for (File f : Objects.requireNonNull(new File(ASSETS, folder).listFiles()))
            if (f.getName().endsWith(".ogg"))
                names.add(f.getName().replace(".ogg", ""));
        return names;
    }

    @Test
    public void everyMaterialAndMotionHasAFile() {
        Set<String> effects = new TreeSet<>(Arrays.asList(SoundPlan.LOOPS));
        SoundPlan textures = new SoundPlan(new Random(7291));
        for (String group : SoundPlan.MATERIALS) {
            Set<String> used = new HashSet<>();
            String last = "";
            for (int i = 0; i < 120; i++) {
                String take = textures.material(group);
                assertNotEquals(last, take);
                last = take;
                used.add(take);
                effects.add(take);
            }
            assertEquals(SoundPlan.count(group), used.size());
        }
        assertEquals(oggs("sfx"), effects);
        for (int i = 0; i < Fleet.COUNT; i++) {
            assertTrue(effects.contains(textures.material(SoundPlan.motion(i))));
            assertTrue(effects.contains(SoundPlan.LOOPS[Fleet.terrain(i)]));
        }
        assertEquals("rotor", SoundPlan.motion(20));
        assertEquals("boat", SoundPlan.motion(21));
        assertEquals("train", SoundPlan.motion(87));
    }

    @Test
    public void narrationKeysAndCaptionsAgree() throws Exception {
        Set<String> lines = new TreeSet<>();
        for (String row : Files.readAllLines(new File(ASSETS, "phrases.txt").toPath(),
                     StandardCharsets.UTF_8)) {
            String[] cells = row.split("[|]");
            assertEquals(2, cells.length);
            assertTrue(lines.add(cells[0]));
            assertFalse(cells[1].isEmpty());
        }
        Set<String> bank = oggs("voice");
        for (int i = 0; i < Fleet.COUNT; i++) {
            assertTrue(lines.contains("find" + i));
            assertTrue(lines.contains("use" + i));
            lines.add("about" + i);
            lines.add("name" + i);
        }
        assertEquals(bank, lines);
        SoundPlan plan = new SoundPlan(new Random(3153));
        for (String key : new String[] {"again", "hint", "pair", "win", "done"}) {
            String last = "";
            for (int j = 0; j < 160; j++) {
                String take = plan.line(key);
                assertNotEquals(take, last);
                assertTrue(bank.contains(take));
                last = take;
            }
        }
        for (int i = 0; i < Level.TITLES.length; i++)
            for (int j = 0; j < 32; j++) assertTrue(bank.contains(plan.praise(i)));
    }
}
