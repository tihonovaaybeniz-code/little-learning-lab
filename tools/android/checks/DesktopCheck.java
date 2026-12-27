package org.littlelearninglab.keepsake;

import java.io.ByteArrayInputStream;
import java.awt.image.BufferedImage;
import java.util.Arrays;
import java.util.Random;
import javax.imageio.ImageIO;

/** 只在本机 JVM 中核对合成样本，不打开窗口。 */
public final class DesktopCheck {
    public static void main(String[] args) throws Exception {
        ImageIO.setUseCache(false);
        Check.run((p,bytes)->{
            BufferedImage image=ImageIO.read(new ByteArrayInputStream(bytes));
            return image!=null && image.getWidth()==p.width && image.getHeight()==p.height;
        });
        if (Picture.inspect(new byte[Picture.MAX_BYTES+1])!=null) throw new AssertionError();
        Random source=new Random(42);
        int n=0;
        for (byte[] template:new byte[][]{Check.PNG,Check.JPG}) {
            for (int i=0;i<template.length;i++) {
                if (Picture.inspect(Arrays.copyOf(template,i))!=null) throw new AssertionError("截断被接受");
                n++;
            }
            for (int i=0;i<2000;i++) {
                byte[] changed=template.clone();
                int index=source.nextInt(changed.length);
                changed[index]^=(byte)(1+source.nextInt(255));
                Picture inspected=Picture.inspect(changed);
                if (template==Check.PNG && inspected!=null) throw new AssertionError("损坏的 PNG 被接受");
                n++;
            }
        }
        System.out.println("截断和损坏输入检查 "+n+"，失败 0");
    }
}
