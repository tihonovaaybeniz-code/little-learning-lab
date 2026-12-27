package org.littlelearninglab.keepsake;

import java.util.zip.CRC32;
import java.util.zip.DataFormatException;
import java.util.zip.Inflater;

/** 只接收画纸经 Godot 编码的静态图，禁止相机信息、注释、外部路径和文件尾附加数据。 */
final class Picture {
    static final int MAX_BYTES=8*1024*1024;
    static final int MAX_SIDE=4096, MAX_PIXELS=8_000_000;
    final int width, height;
    final String mime, suffix;

    private Picture(int width,int height,boolean png) {
        this.width=width;
        this.height=height;
        mime=png ? "image/png" : "image/jpeg";
        suffix=png ? ".png" : ".jpg";
    }

    static boolean allowed(int width,int height) {
        return width>0 && height>0 && width<=MAX_SIDE && height<=MAX_SIDE
                && (long)width*height<=MAX_PIXELS;
    }

    static Picture inspect(byte[] bytes) {
        if (bytes==null || bytes.length<32 || bytes.length>MAX_BYTES) return null;
        if (word(bytes,0)==0x89504e47 && word(bytes,4)==0x0d0a1a0a) return png(bytes);
        if (pair(bytes,0)==0xffd8) return jpeg(bytes);
        return null;
    }

    private static int pair(byte[] b,int i) { return ((b[i]&255)<<8) | (b[i+1]&255); }
    private static int word(byte[] b,int i) { return (pair(b,i)<<16) | pair(b,i+2); }

    private static Picture png(byte[] b) {
        if (b.length<57 || word(b,8)!=13 || word(b,12)!=0x49484452) return null;
        int width=word(b,16), height=word(b,20);
        if (!allowed(width,height) || b[24]!=8 || b[26]!=0 || b[27]!=0 || b[28]!=0) return null;
        int channels;
        switch (b[25]) {
            case 0:channels=1;break;
            case 2:channels=3;break;
            case 4:channels=2;break;
            case 6:channels=4;break;
            default:return null;
        }
        // 校验所有块的 CRC 和完整压缩流，防止截断后仍被宽松的解码器接受。
        int row=1+channels*width, expected=row*height, produced=0;
        byte[] scratch=new byte[8192];
        CRC32 crc=new CRC32();
        Inflater z=new Inflater();
        try {
            int chunks=0;
            for (int pos=8;pos<=b.length-12;) {
                int len=word(b,pos), kind=word(b,pos+4);
                if (++chunks>4096 || len<0 || len>b.length-pos-12) return null;
                int start=pos+8;
                crc.reset();
                crc.update(b,pos+4,len+4);
                if ((int)crc.getValue()!=word(b,start+len)) return null;
                if (kind==0x49484452 && pos==8) {
                    // IHDR 已在分配前检查。
                } else if (kind==0x73524742 && pos==33 && len==1 && (b[start]&255)<=3) {
                    // Godot 默认写入一个 sRGB 色彩声明。
                } else if (kind==0x49444154 && len>0 && !z.finished()) {
                    z.setInput(b,start,len);
                    while (!z.needsInput() && !z.finished()) {
                        int n=z.inflate(scratch);
                        if (n==0 && !z.finished() && !z.needsInput()) return null;
                        if (n>expected-produced) return null;
                        for (int i=(row-produced%row)%row;i<n;i+=row)
                            if ((scratch[i]&255)>4) return null;
                        produced+=n;
                    }
                    if (z.getRemaining()!=0) return null;
                } else if (kind==0x49454e44 && len==0 && pos==b.length-12
                        && z.finished() && produced==expected) {
                    return new Picture(width,height,true);
                } else return null;
                pos+=len+12;
            }
        } catch (DataFormatException invalid) {
            return null;
        } finally {
            z.end();
        }
        return null;
    }

    // 仅接收单次扫描的基线 JFIF，禁止 EXIF、XMP、缩略图、多帧和尾随字节。
    private static Picture jpeg(byte[] b) {
        if (word(b,2)!=0xffe00010 || word(b,6)!=0x4a464946 || b[10]!=0
                || b[11]!=1 || (b[12]&255)>2 || b[13]!=0 || pair(b,14)!=1 || pair(b,16)!=1
                || b[18]!=0 || b[19]!=0 || pair(b,b.length-2)!=0xffd9) return null;
        int width=0, height=0, components=0, tables=0;
        boolean quant=false, huffman=false;
        for (int i=20;i<=b.length-4;) {
            int marker=pair(b,i), n=pair(b,i+2);
            if (n<2 || n>b.length-i-2 || ++tables>32) return null;
            if (marker==0xffdb) quant=true;
            else if (marker==0xffc4) huffman=true;
            else if (marker==0xffc0 && width==0 && n>=11) {
                height=pair(b,i+5);
                width=pair(b,i+7);
                components=b[i+9]&255;
                if (!allowed(width,height) || b[i+4]!=8 || (components!=1 && components!=3)
                        || n!=8+3*components) return null;
            } else if (marker==0xffda && width>0 && quant && huffman && n==6+2*components) {
                if (b[i+4]!=components || i+2+n>=b.length-2) return null;
                for (int j=i+2+n;j<b.length-2;j++) {
                    if ((b[j]&255)==255 && b[++j]!=0) return null;
                }
                // 熵编码还需由 Android 系统解码器完整检查。
                return new Picture(width,height,false);
            } else return null;
            i+=2+n;
        }
        return null;
    }
}
