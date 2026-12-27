package org.littlelearninglab.keepsake;

import android.graphics.Bitmap;
import android.graphics.ImageDecoder;
import android.util.Size;

import java.io.IOException;
import java.nio.ByteBuffer;

/** 只解码调用方提供的内存字节，不读取磁盘或媒体库。 */
final class AndroidDecoder implements Album.Decoder {
    @Override public boolean accepts(Picture picture,byte[] data) {
        Bitmap bitmap=null;
        try {
            ImageDecoder.Source source=ImageDecoder.createSource(ByteBuffer.wrap(data));
            bitmap=ImageDecoder.decodeBitmap(source,(decoder,info,unused)->{
                Size size=info.getSize();
                if (size.getWidth()!=picture.width || size.getHeight()!=picture.height
                        || !picture.mime.equals(info.getMimeType()) || info.isAnimated()) {
                    throw new IllegalArgumentException();
                }
                decoder.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE);
                decoder.setOnPartialImageListener(error->false);
            });
            return bitmap!=null && bitmap.getWidth()==picture.width && bitmap.getHeight()==picture.height;
        } catch (IOException | IllegalArgumentException invalid) {
            return false;
        } finally {
            if (bitmap!=null) bitmap.recycle();
        }
    }
}
