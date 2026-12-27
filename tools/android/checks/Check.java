package org.littlelearninglab.keepsake;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.security.MessageDigest;
import java.util.Arrays;
import java.util.Base64;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

/** 两张 2×2 样本仅来自 Godot 内存填色。核对程序始终只向模拟记录写入。 */
final class Check {
    static final byte[] PNG=Base64.getDecoder().decode("iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAAXNSR0IArs4c6QAAABpJREFUCJlj/Hdn138GBgYGJpeSrQwMDAwMAEE2BQTUEE71AAAAAElFTkSuQmCC");
    static final byte[] JPG=Base64.getDecoder().decode("/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAIBAQEBAQIBAQECAgICAgQDAgICAgUEBAMEBgUGBgYFBgYGBwkIBgcJBwYGCAsICQoKCgoKBggLDAsKDAkKCgr/2wBDAQICAgICAgUDAwUKBwYHCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgr/wAARCAACAAIDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD9SP2TNa1jxH+yv8M/EPiHVrm/1C/+H+jXN9fXs7SzXEz2MLPJI7Es7sxJLEkkkk0UUV+UV/48vV/mfplH+FH0R//Z");
    private static int count=0;

    static void require(boolean ok,String name) {
        count++;
        if (!ok) throw new AssertionError(name);
    }

    private static String digest(byte[] b) throws Exception {
        StringBuilder result=new StringBuilder();
        for (byte v:MessageDigest.getInstance("SHA-256").digest(b)) {
            result.append(Integer.toHexString((v&255)+256).substring(1));
        }
        return result.toString();
    }

    private static final class Memory implements Album.Store, Album.Pending {
        final ByteArrayOutputStream sink=new ByteArrayOutputStream();
        final String fail;
        String name,mime;
        int create,discard,publish;
        boolean closed;

        Memory(String fail) { this.fail=fail; }
        void fault(String at) throws IOException {
            if (at.equals(fail)) throw new IOException();
        }
        @Override public Album.Pending create(String name,String mime) throws IOException {
            create++;
            this.name=name;
            this.mime=mime;
            fault("insert");
            if ("denied".equals(fail)) throw new SecurityException();
            return "nullrow".equals(fail) ? null : this;
        }
        @Override public OutputStream open() throws IOException {
            fault("open");
            if ("nullstream".equals(fail)) return null;
            return new OutputStream(){
                @Override public void write(int b) throws IOException { fault("write"); sink.write(b); }
                @Override public void flush() throws IOException { fault("flush"); }
                @Override public void close() throws IOException { closed=true; fault("close"); }
            };
        }
        @Override public boolean publish() throws IOException {
            if (!closed) throw new IllegalStateException();
            publish++;
            fault("publish");
            return !"zero".equals(fail) && !"discard".equals(fail);
        }
        @Override public void discard() throws IOException { discard++; fault("discard"); }
    }

    private static int await(Album a,int id) throws InterruptedException {
        for (int i=0;i<3000 && a.poll(id)==Album.SAVING;i++) Thread.sleep(2);
        return a.poll(id);
    }

    static void run(Album.Decoder decoder) throws Exception {
        String[] expected={"590f768a7869c07484b640160998938ee2bbd39c8b15138f50662f77798a2cce",
                "9e5626b0dd244bd30391f43d4b67cde1b0eb0e2059c50242300a0f4eaa4a1eaf"};
        Album album=new Album();
        Memory memory=new Memory("");
        require(album.submit(0,PNG,decoder,memory)==Album.OFF && memory.create==0,"默认关闭");
        int token=album.arm();
        album.disarm(token);
        require(album.submit(token,PNG,decoder,memory)==Album.OFF,"撤销许可");
        int expired=album.arm();
        token=album.arm();
        require(album.submit(expired,PNG,decoder,memory)==Album.OFF,"过期许可不可复用");
        require(album.submit(token,PNG,null,null)==Album.UNSUPPORTED,"低版本不写入");
        require(album.submit(token,PNG,decoder,memory)==Album.OFF,"不兼容也消耗许可");

        String[] last=new String[2];
        for (int i=0;i<4;i++) {
            byte[] data=i%2==0 ? PNG : JPG;
            token=album.arm();
            memory=new Memory("");
            byte[] original=data.clone();
            require(album.submit(token,original,decoder,memory)==Album.SAVING,"开始异步保存");
            Arrays.fill(original,(byte)0);
            require(await(album,token)==Album.SAVED && memory.create==1 && memory.publish==1
                    && memory.discard==0 && memory.closed,"成功发布恰好一次");
            require(album.submit(token,data,decoder,memory)==Album.OFF,"已成功不可重放");
            require(memory.name.matches("画作_[0-9a-f-]{36}"+(i%2==0 ? "[.]png" : "[.]jpg"))
                    && !memory.name.equals(last[i%2]),"仅生成匿名文件名且同格式不重名");
            require(memory.mime.equals(i%2==0 ? "image/png" : "image/jpeg"),"匹配类型");
            String hash=digest(memory.sink.toByteArray());
            require(hash.equals(expected[i%2]),"输出与原图一致");
            if (i<2) System.out.println(memory.mime+" 合成样本 SHA-256 "+hash);
            last[i%2]=memory.name;
        }

        for (String issue:new String[]{"insert","nullrow","denied","open","nullstream","write",
                "flush","close","publish","zero","discard"}) {
            token=album.arm();
            memory=new Memory(issue);
            album.submit(token,PNG,decoder,memory);
            require(await(album,token)==Album.FAILED,"失败结果 "+issue);
            boolean rowCreated=!"insert".equals(issue) && !"nullrow".equals(issue) && !"denied".equals(issue);
            require(memory.discard==(rowCreated?1:0),"未发布记录清理 "+issue);
            require(album.submit(token,PNG,decoder,memory)==Album.OFF,"失败不复用许可");
        }
        byte[] badCrc=PNG.clone(), comment=JPG.clone(), oversize=JPG.clone(), exif=JPG.clone(), header=JPG.clone();
        badCrc[60]^=1;
        comment[21]=(byte)254;
        oversize[165]=127;
        exif[3]=(byte)225;
        header[14]=65;
        for (byte[] invalid:new byte[][]{null,new byte[0],new byte[50],badCrc,comment,exif,header,oversize,
                Arrays.copyOf(PNG,PNG.length-1),Arrays.copyOf(JPG,JPG.length+1)}) {
            token=album.arm();
            memory=new Memory("");
            album.submit(token,invalid,decoder,memory);
            require(await(album,token)==Album.INVALID && memory.create==0,"无效数据绝不插入");
            require(album.submit(token,PNG,decoder,memory)==Album.OFF,"无效也消耗许可");
        }
        token=album.arm();
        memory=new Memory("");
        album.submit(token,PNG,(p,b)->false,memory);
        require(await(album,token)==Album.INVALID && memory.create==0,"系统解码失败拒绝写入");

        final CountDownLatch entered=new CountDownLatch(1), resume=new CountDownLatch(1);
        token=album.arm();
        memory=new Memory("");
        album.submit(token,PNG,(p,b)->{
            entered.countDown();
            try { return resume.await(5,TimeUnit.SECONDS) && decoder.accepts(p,b); }
            catch (InterruptedException ignored) { return false; }
        },memory);
        require(entered.await(5,TimeUnit.SECONDS),"进入校验");
        require(album.arm()==0 && album.submit(token,PNG,decoder,memory)==Album.OFF,"在途请求拒绝并发");
        resume.countDown();
        require(await(album,token)==Album.SAVED && memory.create==1,"不叠写");
        require(Picture.allowed(4000,2000) && !Picture.allowed(4000,2001)
                && !Picture.allowed(4097,1) && !Picture.allowed(Integer.MAX_VALUE,Integer.MAX_VALUE),"像素上限");
        System.out.println("内存写入与单次授权检查 "+count+"，失败 0");
    }
}
