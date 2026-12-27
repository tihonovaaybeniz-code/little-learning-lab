package cn.windfleet.island;

import java.io.*;
import java.nio.*;
import java.nio.file.*;
import java.util.*;

/** 导出从游戏几何直接取得的顶点快照，供 Blender 离线出图。 */
public final class Bake {
    public static void main(String[] args) throws Exception {
        Fleet[] all = Fleet.read(new FileInputStream("app/src/main/assets/fleet.txt"));
        Path root = Paths.get("build/baker");
        Files.createDirectories(root);
        for (Fleet f : all) {
            Shape s = Vehicle.make(f);
            ByteBuffer bytes = ByteBuffer.allocate(s.size * 4).order(ByteOrder.LITTLE_ENDIAN);
            bytes.asFloatBuffer().put(s.v);
            Files.write(root.resolve(f.id + ".mesh"), bytes.array());
            // 用分段顶点范围和局部转轴还原可单独编辑的 glTF 部件。
            try (PrintWriter out =
                            new PrintWriter(Files.newBufferedWriter(root.resolve(f.id + ".parts")))) {
                for (Shape.Part p : s.parts)
                    out.println(p.start + "," + p.count + "," + p.motion + "," + p.x + "," + p.y + "," + p.z
                            + "," + p.ax + "," + p.ay + "," + p.az + "," + p.amount);
            }
            System.out.printf(Locale.ROOT, "%d,%s,%d,%d,%s,%s%n", f.id, f.name, s.size / 27, s.parts.size(),
                    Arrays.toString(s.min), Arrays.toString(s.max));
        }
    }
}
