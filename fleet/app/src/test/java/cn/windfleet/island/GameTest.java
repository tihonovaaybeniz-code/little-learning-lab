package cn.windfleet.island;

import static cn.windfleet.island.Level.*;
import static org.junit.Assert.*;

import java.io.*;
import java.math.BigInteger;
import java.util.*;
import org.junit.Test;

/** 使用与界面相同的输入入口，从题面求解，验证结果和关内约束。 */
public final class GameTest {
    @Test
    public void catalogue() throws Exception {
        Fleet[] all = Fleet.read(new FileInputStream("src/main/assets/fleet.txt"));
        HashSet<String> names = new HashSet<>(), uses = new HashSet<>();
        HashSet<Integer> mesh = new HashSet<>();
        for (Fleet f : all) {
            assertTrue(names.add(f.name));
            assertTrue(uses.add(f.purpose));
            assertEquals(f.name.length(), f.pinyin.split(" ").length);
            Shape s = Vehicle.make(f);
            assertTrue(s.size > 3000);
            assertEquals(0, s.size % 27);
            int count = 0;
            for (Shape.Part p : s.parts) {
                assertEquals(count, p.start);
                count += p.count;
            }
            assertEquals(count, s.vertices());
            for (int i = 0; i < s.size; i += 9) {
                float a = s.v[i + 3], b = s.v[i + 4], c = s.v[i + 5];
                assertEquals(1f, a * a + b * b + c * c, .002f);
            }
            assertTrue(f.name, mesh.add(Arrays.hashCode(s.v)));
            Shape repainted = Vehicle.make(f.repainted(7));
            assertFalse("未绑定漆色 " + f.name, Arrays.equals(s.v, repainted.v));
            assertEquals(s.size, repainted.size);
            assertTrue(new File("src/main/assets/vehicles/" + f.id + ".webp").length() > 1200);
            for (String type : new String[] {"name", "use", "about", "find"})
                assertTrue(new File("src/main/assets/voice/" + type + f.id + ".ogg").length() > 1000);
        }
    }

    // 不依赖随机种子，枚举每一组可能的已选项，确认贪心选车不会走进无候选的死角。
    private void extend(BitSet[] choices, BitSet remaining, int from, int count) {
        assertFalse(remaining.isEmpty());
        if (count == 1)
            return;
        for (int i = remaining.nextSetBit(from); i >= 0; i = remaining.nextSetBit(i + 1)) {
            BitSet next = (BitSet) remaining.clone();
            next.and(choices[i]);
            extend(choices, next, i + 1, count - 1);
        }
    }

    @Test
    public void silhouettes() {
        for (int tier = 0; tier < 3; tier++) {
            BitSet[] pairs = new BitSet[Fleet.COUNT];
            BitSet ids = new BitSet(Fleet.COUNT);
            for (int a = 0; a < Fleet.COUNT; a++) {
                ids.set(a);
                pairs[a] = new BitSet(Fleet.COUNT);
                for (int b = 0; b < Fleet.COUNT; b++) {
                    boolean valid = compatible(a, b, SHADOW, tier);
                    assertEquals(valid, compatible(b, a, PARK, tier));
                    assertEquals(valid, compatible(b, a, SHADOW, tier));
                    if (valid)
                        pairs[a].set(b);
                }
            }
            assertFalse(pairs[66].get(2));
            assertFalse(pairs[66].get(63));
            assertTrue(pairs[0].get(40));
            extend(pairs, ids, 0, tier == 0 ? 3 : 4);
        }
    }

    private int locate(int[] list, int target) {
        int found = -1;
        for (int i = 0; i < list.length; i++)
            if (list[i] == target) {
                assertEquals("答案重复", -1, found);
                found = i;
            }
        assertTrue(found >= 0);
        return found;
    }

    private void route(Board b) {
        Level l = b.level;
        int[] parent = new int[l.blocked.length];
        Arrays.fill(parent, -1);
        parent[l.start] = l.start;
        ArrayDeque<Integer> queue = new ArrayDeque<>(), stack = new ArrayDeque<>();
        queue.add(l.start);
        while (!queue.isEmpty()) {
            int cell = queue.removeFirst();
            for (int i = 0; i < parent.length; i++) {
                if (l.blocked[i] || parent[i] != -1)
                    continue;
                int d = Math.abs(cell / l.cols - i / l.cols) + Math.abs(cell % l.cols - i % l.cols);
                if (d == 1) {
                    parent[i] = cell;
                    queue.addLast(i);
                }
            }
        }
        assertTrue(parent[l.end] >= 0);
        for (int p = l.end; p != l.start; p = parent[p]) stack.push(p);
        assertEquals(Board.WRONG, b.press(l.end));
        b.press(stack.peek());
        b.backOne();
        assertEquals(l.start, b.car);
        while (!stack.isEmpty()) {
            assertTrue(l.neighbor(b.car, b.advice()));
            b.press(stack.pop());
        }
    }

    private void solve(Level l) {
        Board b = new Board(l);
        int[] ids = l.choices;
        if (l.mode == SHADOW || l.mode == PARK)
            for (int i = 0; i < ids.length; i++)
                for (int j = 0; j < i; j++) assertTrue(compatible(ids[i], ids[j], l.mode, l.difficulty));
        switch (l.mode) {
            case MEMORY -> {
                b.tick(7f);
                for (int i = 0; i < ids.length; i++)
                    if (!b.used[i]) {
                        assertEquals(Board.STARTED, b.press(i));
                        assertEquals(Board.IGNORED, b.press(i));
                        int twin = -1;
                        for (int j = i + 1; j < ids.length; j++)
                            if (ids[j] == ids[i]) {
                                assertEquals(-1, twin);
                                twin = j;
                            }
                        assertTrue(twin >= 0);
                        b.press(twin);
                    }
            }
            case JIGSAW -> {
                assertTrue(b.progress() < b.goal());
                for (int i = 0; i < l.sample.length; i++)
                    for (int j = l.sample[i]; j > 0 && j < 4; j++) b.press(i);
            }
            case ROUTE -> route(b);
            case PARK -> {
                for (int i = 0; i < ids.length; i++) {
                    b.press(i);
                    int bay = locate(l.sample, ids[i]);
                    assertEquals(Board.WRONG, b.park((bay + 1) % ids.length));
                    b.park(bay);
                    assertTrue(b.filled(bay));
                }
            }
            case ORDER -> {
                assertEquals(Board.WRONG, b.press(locate(ids, l.sample[1])));
                for (int id : l.sample) b.press(locate(ids, id));
            }
            case RACE -> {
                Drive d = new Drive(l.target, l.answer, l.difficulty, l.seed);
                // 每 150 ms 看一次下一颗星，用左右两键实际换道。
                for (int k = 0; k < 270 && !d.done(); k++) {
                    d.change(Integer.compare(d.lanes[0], d.lane));
                    for (int i = 0; i < 3; i++) d.tick(.05f);
                }
                assertTrue(d.done());
                assertEquals(l.answer, d.hits);
                return;
            }
            default -> {
                int value = l.target;
                if (l.mode == COUNT) {
                    value = 0;
                    for (int i : l.sample)
                        if (i == l.target)
                            value++;
                }
                if (l.mode == PATTERN) {
                    int period = l.sample.length / 2;
                    for (int i = 0; i < period; i++) assertEquals(l.sample[i], l.sample[i + period]);
                    value = l.sample[period];
                }
                if (l.mode == STORY)
                    value = TEAMS[l.story][l.round];
                int choice = locate(ids, value);
                assertEquals(Board.WRONG, b.press((choice + 1) % ids.length));
                b.press(choice);
            }
        }
        assertTrue(TITLES[l.mode], b.finished);
        // 刚答对、界面还在播放奖励动画时杀掉进程，再进入当前关卡必须推进，不能锁住正确选项。
        Board restored = new Board(l);
        restored.load(b.save());
        assertTrue("答对时中断，未能恢复完成状态 " + TITLES[l.mode], restored.finished);
        assertEquals(Board.IGNORED, b.press(0));
    }

    @Test
    public void campaignAndPractice() {
        int[] totals = new int[TITLES.length];
        for (int i = 1; i <= 24000; i++) {
            BigInteger n = BigInteger.valueOf(i);
            int mode = modeFor(n);
            int diff = tier(n, 1);
            Level l = new Level(n, mode, diff, 0, false);
            totals[mode]++;
            for (;;) {
                solve(l);
                if (l.round + 1 == l.rounds)
                    break;
                l = l.next();
            }
        }
        for (int k : totals) assertEquals(2000, k);
        for (int m = 0; m < 12; m++)
            for (int d = 0; d < 3; d++)
                for (int j = 1; j <= 200; j++) {
                    BigInteger key = BigInteger.TEN.pow(60).add(BigInteger.valueOf(j));
                    Level l = new Level(key, m, d, 0, true);
                    for (;;) {
                        solve(l);
                        if (l.round + 1 == l.rounds)
                            break;
                        l = l.next();
                    }
                }
    }

    @Test
    public void interruption() {
        for (int m = 0; m < 12; m++) {
            Level l = new Level(BigInteger.TEN, m, 1, 0, true);
            Level reloaded = new Level(l.number, m, 1, 0, true);
            assertArrayEquals(l.choices, reloaded.choices);
            assertArrayEquals(l.blocked, reloaded.blocked);
            assertArrayEquals(l.sample, reloaded.sample);
            Board a = new Board(l), b = new Board(reloaded);
            if (m == MEMORY) {
                a.tick(7);
                a.press(0);
                a.press(a.advice());
            }
            if (m == PARK) {
                a.press(0);
                a.park(a.advice());
            }
            if (m == ROUTE || m == ORDER || m == JIGSAW)
                a.press(a.advice());
            b.load(a.save());
            assertEquals(a.save(), b.save());
        }
        Drive d = new Drive(32, 0, 0, 123);
        for (int i = 0; i < 470; i++) d.tick(.05f);
        Drive other = new Drive(32, 0, 0, 123);
        other.load(d.save());
        other.ready = 0;
        assertEquals(d.save(), other.save());
        for (int i = 0; i < 400; i++) {
            d.tick(.05f);
            other.tick(.05f);
        }
        assertEquals(d.save(), other.save());
        assertFalse(d.done());
    }

    @Test
    public void wrongPairAndBoundaries() {
        Level l = new Level(BigInteger.valueOf(38), MEMORY, 2, 0, false);
        Board a = new Board(l);
        assertEquals(Board.IGNORED, a.press(0));
        a.tick(10);
        a.press(0);
        int j = 1;
        while (l.choices[j] == l.choices[0]) j++;
        assertEquals(Board.WRONG, a.press(j));
        assertEquals(Board.IGNORED, a.press(0));
        a.tick(1);
        assertEquals(-1, a.chosen);
        assertFalse(a.shown(j));
        assertEquals(0, a.count);
        Drive d = new Drive(0, 6, 0, 2);
        for (int i = 0; i < 10; i++) d.change(-1);
        assertEquals(-1, d.lane);
        for (int i = 0; i < 10; i++) d.change(1);
        assertEquals(1, d.lane);
    }
}
