package org.littlelearninglab.keepsake;

import android.app.Activity;
import android.content.ContentResolver;
import android.content.ContentValues;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.provider.MediaStore;

import java.io.IOException;
import java.io.OutputStream;

/** 挂在 Godot 的进程内桥。无路径、媒体查询、外部意图、应用身份或自定义标题入口。 */
public final class Keepsake {
    private static final Album ALBUM=new Album();

    private Keepsake() {}

    public static boolean available(Activity activity) {
        try {
            return Build.VERSION.SDK_INT>=29 && activity!=null && !activity.isFinishing()
                    && !activity.isDestroyed() && Environment.MEDIA_MOUNTED.equals(Environment.getExternalStorageState());
        } catch (RuntimeException | LinkageError unavailable) {
            return false;
        }
    }

    public static int arm(Activity activity) {
        try {
            return available(activity) && activity.hasWindowFocus() ? ALBUM.arm() : 0;
        } catch (RuntimeException | LinkageError unavailable) {
            return 0;
        }
    }

    public static void disarm(int ticket) { ALBUM.disarm(ticket); }
    public static int poll(int ticket) { return ALBUM.poll(ticket); }

    public static int save(Activity activity,int ticket,byte[] picture) {
        try {
            if (!available(activity) || !activity.hasWindowFocus()) return ALBUM.submit(ticket,null,null,null);
            // 仅在前台明确提交后才获取系统写入接口。工作线程不保留 Activity。
            ContentResolver resolver=activity.getApplicationContext().getContentResolver();
            return ALBUM.submit(ticket,picture,new AndroidDecoder(),new Gallery(resolver));
        } catch (RuntimeException | LinkageError | OutOfMemoryError failed) {
            ALBUM.disarm(ticket);
            return Album.FAILED;
        }
    }

    /** 独立类只在 Android 10 及以上加载，低版本只会检查能力。 */
    private static final class Gallery implements Album.Store {
        final ContentResolver resolver;
        Gallery(ContentResolver resolver) { this.resolver=resolver; }

        @Override public Album.Pending create(String name,String mime) {
            Uri collection=MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY);
            ContentValues values=new ContentValues();
            values.put(MediaStore.MediaColumns.DISPLAY_NAME,name);
            values.put(MediaStore.MediaColumns.MIME_TYPE,mime);
            values.put(MediaStore.MediaColumns.RELATIVE_PATH,Environment.DIRECTORY_PICTURES+"/小芽成长乐园/");
            values.put(MediaStore.MediaColumns.IS_PENDING,1);
            Row row=new Row(resolver);
            row.uri=resolver.insert(collection,values);
            return row.uri==null ? null : row;
        }
    }

    private static final class Row implements Album.Pending {
        final ContentResolver resolver;
        Uri uri;

        Row(ContentResolver resolver) { this.resolver=resolver; }
        @Override public OutputStream open() throws IOException {
            return resolver.openOutputStream(uri,"w");
        }
        @Override public boolean publish() {
            ContentValues values=new ContentValues();
            values.put(MediaStore.MediaColumns.IS_PENDING,0);
            return resolver.update(uri,values,null,null)==1;
        }
        @Override public void discard() {
            resolver.delete(uri,null,null);
        }
    }
}
