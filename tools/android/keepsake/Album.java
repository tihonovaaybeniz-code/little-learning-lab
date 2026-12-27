package org.littlelearninglab.keepsake;

import java.io.IOException;
import java.io.OutputStream;
import java.util.Arrays;
import java.util.UUID;

/** 单次许可和一次写入事务。仅凭本次插入返回的临时对象才能发布或清理。 */
final class Album {
    static final int OFF=0, READY=1, SAVING=2, SAVED=3, UNSUPPORTED=4, INVALID=5, FAILED=6;

    interface Decoder {
        boolean accepts(Picture picture,byte[] data) throws IOException;
    }
    interface Store {
        Pending create(String name,String mime) throws IOException;
    }
    interface Pending {
        OutputStream open() throws IOException;
        boolean publish() throws IOException;
        void discard() throws IOException;
    }

    private int owner, state=OFF;

    synchronized int arm() {
        if (state==SAVING) return 0;
        if (owner==Integer.MAX_VALUE) owner=0;
        state=READY;
        return ++owner;
    }

    synchronized void disarm(int token) {
        if (token==owner && state==READY) state=OFF;
    }

    synchronized int poll(int token) {
        return token>0 && token==owner ? state : OFF;
    }

    synchronized int submit(int token,byte[] data,Decoder decoder,Store store) {
        if (token<=0 || token!=owner || state!=READY) return OFF;
        // 许可在校验、分配和调用系统之前就消耗，失败后不能自动重试。
        state=SAVING;
        if (decoder==null || store==null) return state=UNSUPPORTED;
        if (data==null || data.length<32 || data.length>Picture.MAX_BYTES) return state=INVALID;
        byte[] staged=null;
        try {
            // 和调用方隔离，避免校验后被修改。线程闭包只保留本次字节和写入接口。
            final byte[] copy=staged=data.clone();
            new Thread(()->{
                int result=FAILED;
                try {
                    result=write(copy,decoder,store);
                } finally {
                    Arrays.fill(copy,(byte)0);
                    synchronized(Album.this) { state=result; }
                }
            },"KeepsakeExport").start();
            return SAVING;
        } catch (RuntimeException | LinkageError | OutOfMemoryError failure) {
            if (staged!=null) Arrays.fill(staged,(byte)0);
            return state=FAILED;
        }
    }

    private static int write(byte[] data,Decoder decoder,Store store) {
        Pending row=null;
        boolean published=false;
        try {
            Picture p=Picture.inspect(data);
            if (p==null || !decoder.accepts(p,data)) return INVALID;
            String name="画作_"+UUID.randomUUID().toString()+p.suffix;
            row=store.create(name,p.mime);
            if (row==null) return FAILED;
            try (OutputStream stream=row.open()) {
                if (stream==null) return FAILED;
                stream.write(data);
                stream.flush();
            }
            published=row.publish();
            return published ? SAVED : FAILED;
        } catch (IOException | RuntimeException | LinkageError | OutOfMemoryError failure) {
            return FAILED;
        } finally {
            if (row!=null && !published) {
                try { row.discard(); }
                catch (IOException | RuntimeException | LinkageError | OutOfMemoryError ignored) {
                    // 系统服务不可用时保持未发布，交由系统回收超期记录，不扫描相册。
                }
            }
        }
    }
}
