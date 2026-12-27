package cn.windfleet.island;

import static android.opengl.GLES20.*;
import static java.lang.Math.*;

import android.content.Context;
import android.graphics.Bitmap;
import android.opengl.GLSurfaceView;
import android.opengl.GLUtils;
import android.opengl.Matrix;
import android.util.Log;
import java.io.IOException;
import java.io.InputStream;
import java.nio.*;
import java.util.List;
import javax.microedition.khronos.egl.*;
import javax.microedition.khronos.opengles.GL10;

/** 仅在展车和驾驶界面按需绘制。主线程每帧传递快照，不允许两个线程同时改写游戏状态。 */
final class Stage extends GLSurfaceView implements GLSurfaceView.Renderer {
    static final String TAG = "Windfleet3D";

    static final class Frame {
        int vehicle, terrain, swatch;
        boolean driving;
        float angle, tilt, action, clock, spin;
        float centerX = .5f, centerY = .428f, w = .68f, h = .44f;
        float x, lean, next, distance, bend, boost;
        int[] lanes;
        int token;

        Frame(int vehicle, int token) {
            this.vehicle = vehicle;
            this.token = token;
        }

        Frame(Drive d, int token) {
            this(d.vehicle, token);
            driving = true;
            terrain = d.terrain;
            clock = d.clock;
            x = d.x;
            lean = d.lean;
            distance = d.distance;
            bend = d.bend;
            boost = d.boost;
            next = d.next;
            lanes = d.lanes.clone();
        }
    }

    private static FloatBuffer data(float[] values) {
        FloatBuffer b =
                ByteBuffer.allocateDirect(values.length * 4).order(ByteOrder.nativeOrder()).asFloatBuffer();
        b.put(values);
        b.position(0);
        return b;
    }

    private static final class Mesh {
        final int buffer, vertices;
        final float[] mid = new float[3], size = new float[3];
        final List<Shape.Part> parts;

        Mesh(Shape shape) {
            parts = shape.parts;
            vertices = shape.vertices();
            int[] ids = {0};
            glGenBuffers(1, ids, 0);
            buffer = ids[0];
            glBindBuffer(GL_ARRAY_BUFFER, buffer);
            glBufferData(GL_ARRAY_BUFFER, shape.size * 4, data(shape.v), GL_STATIC_DRAW);
            for (int i = 0; i < 3; i++) {
                mid[i] = (shape.max[i] + shape.min[i]) * .5f;
                size[i] = shape.max[i] - shape.min[i];
            }
        }

        void release() {
            glDeleteBuffers(1, new int[] {buffer}, 0);
        }
    }

    private static final String VS = """
        uniform mat4 pv, model;
        uniform float bend;
        attribute vec3 position, normal, paint;
        varying vec3 tint,norm,world;
        varying vec2 disc;
        void main(){
            vec4 p=model*vec4(position,1.);
            float z=min(0.,p.z);
            p.x+=bend*z*z;
            world=p.xyz; disc=position.xz;
            norm=normalize(mat3(model)*normal);
            tint=paint;
            gl_Position=pv*p;
        }
        """;
    private static final String FS = """
        precision mediump float;
        varying vec3 tint,norm,world;
        varying vec2 disc;
        uniform vec2 weather;
        uniform vec3 eye;
        uniform float fog, style;
        void main(){
            if(style>0.5 && style<1.5) {
                float r=length(disc);
                float alpha=(1.0-smoothstep(.15,1.,r))*.25;
                gl_FragColor=vec4(.13,.17,.23,alpha);
                return;
            }
            vec3 n=normalize(norm);
            vec3 key=normalize(vec3(-.56,.93,.41));
            vec3 v=normalize(eye-world);
            float d=max(.0,dot(n,key));
            float back=max(0.,dot(n,normalize(vec3(.4,.6,-.8))));
            float spec=pow(max(0.,dot(n,normalize(key+v))),29.);
            float rim=pow(1.-clamp(dot(n,v),0.,1.),3.)*max(0.,n.y+.24);
            vec3 hemi=mix(vec3(.62,.64,.71),vec3(.84,.89,.97),n.y*.5+.5);
            vec3 lighting=hemi+vec3(.37,.33,.285)*d+back*.115;
            vec3 rgb=tint*mix(lighting,lighting*.865,fog*.83);
            rgb+=vec3(.99,.966,.887)*(spec*.19+rim*.128);
            if(style>1.5 && style<2.5)rgb=tint;
            // 只给地形应用路边色带与水波，坐标来自循环的路块，避免贴图跟着摄像机滑动。
            if(style>2.5){
                float dx=abs(disc.x);
                if(weather.x==1. && abs(world.y+.009)<.005){
                    float a=sin(disc.x*2.+disc.y*2.618+weather.y*1.1);
                    float b=cos(disc.x*4.-disc.y*4.712+weather.y*.9);
                    rgb=mix(vec3(.058,.659,.762),vec3(.26,.875,.898),.45+a*.16+b*.09);
                    rgb+=smoothstep(1.71,2.,a+b)*.24;
                }
                if(weather.x==0.||weather.x==3.){
                    float garden=1.-smoothstep(.01,.045,abs(world.y+.075));
                    float shade=.8+.2*smoothstep(6.,8.5,dx);
                    vec3 turf=mix(vec3(.476,.792,.277),vec3(.721,.91,.369),.52+.19*sin(dx*2.3+disc.y*.784));
                    rgb=mix(rgb,turf*shade,garden*step(5.81,dx));
                    if(dx<5.3 && world.y<.01)rgb*=.955+.042*cos(dx*1.745);
                }
            }
            float haze=smoothstep(17.,80.,-world.z)*fog;
            gl_FragColor=vec4(mix(rgb,vec3(.78,.94,1.),haze),1.);
        }
        """;
    private static final String SKY_VERTEX = """
        attribute vec2 point;
        varying vec2 uv;
        void main(){
            gl_Position=vec4(point,0.,1.);
            uv=vec2(.5+point.x*.5,.5-point.y*.5);
        }
        """;
    private static final String SKY_FRAGMENT = """
        precision mediump float;
        varying vec2 uv;
        uniform sampler2D picture;
        uniform float landscape;
        void main(){
            if(landscape<.5) {
                gl_FragColor=texture2D(picture,uv);
            } else {
                float t=smoothstep(-.1,.38,uv.y);
                vec3 c=mix(vec3(.208,.735,.978),vec3(.78,.94,1.),t);
                float sun=length((uv-vec2(.79,.14))*vec2(1.76,1.));
                c+=vec3(.28,.14,0.)*(1.-smoothstep(.0,.282,sun));
                c=mix(c,vec3(1.,.99,.797),1.-smoothstep(.047,.053,sun));
                gl_FragColor=vec4(c,1.);
            }
        }
        """;
    private final Fleet[] fleet;
    private final float[] proj = new float[16], view = new float[16], pv = new float[16],
                          model = new float[16], temp = new float[16];
    private final FloatBuffer square = data(new float[] {-1, -1, 1, -1, -1, 1, 1, 1});
    private int width = 1, height = 1, shader, skyProgram, tex, texKind = -1, uPv, uModel, uEye, uStyle,
                uFog, uBend, uLand, uPicture, uWeather;
    private int current = -1, environment = -1;
    private Mesh car, star, disc;
    private final Mesh[] tiles = new Mesh[4];
    private volatile Frame frame;
    volatile int presented = -1;
    // 暂停时 Canvas 不会持续重绘。三维线程完成新场景后，需要主线程再画一次透明覆盖层。
    private volatile Runnable onPresented;

    void setOnPresented(Runnable callback) {
        onPresented = callback;
    }

    volatile boolean fault;
    private int lastError;

    Stage(Context context, Fleet[] fleet) {
        super(context);
        this.fleet = fleet;
        setEGLContextClientVersion(2);
        setEGLConfigChooser((egl, display) -> {
            // 部分旧手机不支持多重采样，保留普通深度缓冲的回退方案。
            for (int samples : new int[] {4, 2, 0}) {
                int[] attr = {EGL10.EGL_RENDERABLE_TYPE, 4, EGL10.EGL_RED_SIZE, 8, EGL10.EGL_GREEN_SIZE, 8,
                        EGL10.EGL_BLUE_SIZE, 8, EGL10.EGL_DEPTH_SIZE, 16, EGL10.EGL_SAMPLES, samples,
                        EGL10.EGL_NONE};
                EGLConfig[] config = new EGLConfig[1];
                int[] n = {0};
                if (egl.eglChooseConfig(display, attr, config, 1, n) && n[0] > 0)
                    return config[0];
            }
            throw new IllegalStateException("设备不支持三维显示");
        });
        setRenderer(this);
        setRenderMode(RENDERMODE_WHEN_DIRTY);
        setPreserveEGLContextOnPause(true);
    }

    void submit(Frame next) {
        frame = next;
        requestRender();
    }

    private static int compile(int type, String code) {
        int s = glCreateShader(type);
        glShaderSource(s, code);
        glCompileShader(s);
        int[] status = {0};
        glGetShaderiv(s, GL_COMPILE_STATUS, status, 0);
        if (status[0] == 0)
            throw new IllegalStateException(glGetShaderInfoLog(s));
        return s;
    }

    private static int program(String vs, String fs, String... names) {
        int v = compile(GL_VERTEX_SHADER, vs), f = compile(GL_FRAGMENT_SHADER, fs), p = glCreateProgram();
        glAttachShader(p, v);
        glAttachShader(p, f);
        for (int i = 0; i < names.length; i++) glBindAttribLocation(p, i, names[i]);
        glLinkProgram(p);
        glDeleteShader(v);
        glDeleteShader(f);
        int[] ok = {0};
        glGetProgramiv(p, GL_LINK_STATUS, ok, 0);
        if (ok[0] == 0)
            throw new IllegalStateException(glGetProgramInfoLog(p));
        return p;
    }

    @Override
    public void onSurfaceCreated(GL10 gl, EGLConfig cfg) {
        current = environment = texKind = presented = -1;
        car = null;
        fault = false;
        java.util.Arrays.fill(tiles, null);
        try {
            shader = program(VS, FS, "position", "normal", "paint");
            skyProgram = program(SKY_VERTEX, SKY_FRAGMENT, "point");
            uWeather = glGetUniformLocation(shader, "weather");
            uPv = glGetUniformLocation(shader, "pv");
            uModel = glGetUniformLocation(shader, "model");
            uEye = glGetUniformLocation(shader, "eye");
            uStyle = glGetUniformLocation(shader, "style");
            uFog = glGetUniformLocation(shader, "fog");
            uBend = glGetUniformLocation(shader, "bend");
            uLand = glGetUniformLocation(skyProgram, "landscape");
            uPicture = glGetUniformLocation(skyProgram, "picture");
            int[] textures = {0};
            glGenTextures(1, textures, 0);
            tex = textures[0];
            glBindTexture(GL_TEXTURE_2D, tex);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
            star = new Mesh(Scenery.star());
            disc = new Mesh(Scenery.shadow());
            Log.i(TAG, "渲染器 " + glGetString(GL_RENDERER));
        } catch (RuntimeException e) {
            fault = true;
            Log.e(TAG, "初始化异常", e);
        }
    }

    @Override
    public void onSurfaceChanged(GL10 gl, int w, int h) {
        width = w;
        height = h;
        glViewport(0, 0, w, h);
    }

    private InputStream background(String name) throws IOException {
        try {
            return getContext().getAssets().open("scenes/" + name + ".webp");
        } catch (java.io.FileNotFoundException missing) {
            Log.w(TAG, "缺少展车背景 " + name + "，改用海湾展台");
            return getContext().getAssets().open("scenes/garage.webp");
        }
    }

    private void sky(boolean driving, int type) {
        glDisable(GL_DEPTH_TEST);
        glUseProgram(skyProgram);
        glActiveTexture(GL_TEXTURE0);
        glBindTexture(GL_TEXTURE_2D, tex);
        if (texKind < 0 || (!driving && type != texKind)) {
            String name = Fleet.SCENES[type];
            try (InputStream source = background(name)) {
                Bitmap b = Art.decode(source);
                GLUtils.texImage2D(GL_TEXTURE_2D, 0, b, 0);
                b.recycle();
                texKind = type;
            } catch (IOException e) {
                throw new IllegalStateException(e);
            }
        }
        glUniform1f(uLand, driving ? 1 : 0);
        glUniform1i(uPicture, 0);
        glBindBuffer(GL_ARRAY_BUFFER, 0);
        glEnableVertexAttribArray(0);
        glVertexAttribPointer(0, 2, GL_FLOAT, false, 0, square);
        glDisableVertexAttribArray(1);
        glDisableVertexAttribArray(2);
        glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
        glUseProgram(shader);
        glEnable(GL_DEPTH_TEST);
        glDepthFunc(GL_LEQUAL);
        for (int i = 0; i < 3; i++) glEnableVertexAttribArray(i);
        glUniform1f(uFog, driving ? 1 : 0);
        glUniform1f(uStyle, 0);
    }

    private void camera(float x, float y, float z, float tx, float ty, float tz, float bend) {
        Matrix.setLookAtM(view, 0, x, y, z, tx, ty, tz, 0, 1, 0);
        Matrix.multiplyMM(pv, 0, proj, 0, view, 0);
        glUniformMatrix4fv(uPv, 1, false, pv, 0);
        glUniform3f(uEye, x, y, z);
        glUniform1f(uBend, bend);
    }

    private void bind(Mesh mesh) {
        glBindBuffer(GL_ARRAY_BUFFER, mesh.buffer);
        for (int i = 0; i < 3; i++) glVertexAttribPointer(i, 3, GL_FLOAT, false, Shape.STRIDE * 4, i * 12);
    }

    private void position(float x, float y, float z) {
        Matrix.setIdentityM(model, 0);
        Matrix.translateM(model, 0, x, y, z);
    }

    private void draw(Mesh mesh) {
        bind(mesh);
        glUniformMatrix4fv(uModel, 1, false, model, 0);
        glDrawArrays(GL_TRIANGLES, 0, mesh.vertices);
    }

    private void shadow(float x, float y, float z, float rx, float rz) {
        position(x, y, z);
        Matrix.scaleM(model, 0, rx, 1, rz);
        glEnable(GL_BLEND);
        glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
        glDepthMask(false);
        glUniform1f(uStyle, 1);
        draw(disc);
        glUniform1f(uStyle, 0);
        glDepthMask(true);
        glDisable(GL_BLEND);
    }

    private void vehicle(float action, float rolls, float rotors) {
        bind(car);
        for (Shape.Part p : car.parts) {
            float[] matrix = model;
            if (p.motion != Shape.STILL) {
                matrix = temp;
                System.arraycopy(model, 0, temp, 0, 16);
                if (p.motion == Shape.LIFT || p.motion == Shape.SLIDE)
                    Matrix.translateM(temp, 0, p.ax * p.amount * action, p.ay * p.amount * action,
                            p.az * p.amount * action);
                else {
                    float a = p.motion == Shape.ROLL  ? rolls
                            : p.motion == Shape.ROTOR ? rotors
                                                      : p.amount * action;
                    Matrix.translateM(temp, 0, p.x, p.y, p.z);
                    Matrix.rotateM(temp, 0, a, p.ax, p.ay, p.az);
                    Matrix.translateM(temp, 0, -p.x, -p.y, -p.z);
                }
            }
            glUniformMatrix4fv(uModel, 1, false, matrix, 0);
            glDrawArrays(GL_TRIANGLES, p.start, p.count);
        }
    }

    private void display(Frame f) {
        sky(false, Fleet.scene(f.vehicle));
        double a = toRadians(f.angle), el = toRadians(f.tilt);
        float radius = (float) hypot(car.size[0], car.size[2]);
        float vertical = (float) (car.size[1] * cos(el) + radius * sin(el));
        float unit = min(width * f.w / radius, height * f.h / vertical);
        float pw = width / unit, ph = height / unit;
        Matrix.orthoM(proj, 0, -pw * f.centerX, pw * (1 - f.centerX), -ph * (1 - f.centerY), ph * f.centerY,
                .15f, 65);
        camera((float) (-18 * sin(a) * cos(el)), (float) (18 * sin(el)), (float) (18 * cos(a) * cos(el)), 0,
                0, 0, 0);
        float ground = -car.size[1] * .5f;
        shadow(.05f, ground - .036f, 0, car.size[0] * .716f, car.size[2] * .835f);
        float bob = (float) sin(f.clock * 2.1) * .018f;
        if (Fleet.terrain(f.vehicle) == Fleet.SKY)
            bob += (float) sin(f.clock * 2.6) * .067f + .089f;
        if (Fleet.terrain(f.vehicle) == Fleet.SEA)
            bob += (float) sin(f.clock * 2.5) * .047f;
        // 驾驶舱随动作轻微俯仰，普通车辆会向前滑出再回位。
        boolean mobile = true;
        for (Shape.Part part : car.parts)
            if (part.motion == Shape.PIVOT || part.motion == Shape.SLIDE || part.motion == Shape.LIFT)
                mobile = false;
        float move = mobile ? f.action * .117f : 0;
        position(-move * car.size[0], bob + f.action * .046f, 0);
        Matrix.rotateM(model, 0, f.action * (mobile ? 5.5f : 1.15f), 0, 0, 1);
        Matrix.rotateM(model, 0, f.action * (mobile ? 22 : 3), 0, 1, 0);
        Matrix.translateM(model, 0, -car.mid[0], -car.mid[1], -car.mid[2]);
        vehicle(f.action, f.spin,
                f.spin * 2.25f
                        + (f.vehicle == 41 || f.vehicle == 20 || f.vehicle == 47 ? f.clock * 93 : 0));
    }

    private void drive(Frame f) {
        if (environment != f.terrain) {
            for (int i = 0; i < tiles.length; i++) {
                if (tiles[i] != null)
                    tiles[i].release();
                tiles[i] = new Mesh(Scenery.tile(f.terrain, i));
            }
            environment = f.terrain;
        }
        sky(true, 0);
        float aspect = (float) width / height;
        float fov = 52 + f.boost * 4 + max(0, (1.42f - aspect) * 22);
        Matrix.perspectiveM(proj, 0, fov, aspect, .22f, 108);
        camera(f.x * 1.44f, 5.41f, 9.82f, f.x * .61f, .65f, -8.21f, f.bend);
        glUniform2f(uWeather, f.terrain, f.clock % 62.832f);
        glUniform1f(uStyle, 3);
        int base = (int) (f.distance / 24);
        for (int i = 0; i <= 4; i++) {
            position(0, 0, (f.distance % 24) - i * 24);
            draw(tiles[(i + base) % 4]);
        }
        glUniform1f(uStyle, 0);
        float ground = f.terrain == Fleet.RAIL ? .212f : .043f;
        for (int i = 0; i < 4; i++) {
            float z = -f.next - i * Drive.GAP, x = f.lanes[i] * 3.6f;
            shadow(x, ground, z, .853f, .817f);
            position(x, ground + 1.357f + (float) sin(f.clock * 3.57 + i) * .136f, z);
            Matrix.rotateM(model, 0, -10, 1, 0, 0);
            Matrix.rotateM(model, 0, (float) sin(f.clock * 2.3 + i) * 13, 0, 1, 0);
            Matrix.rotateM(model, 0, (float) sin(f.clock * 2.6 + i) * 9, 0, 0, 1);
            float scale = .889f + min(1.1f, -z * .018f);
            Matrix.scaleM(model, 0, scale, scale, scale);
            glUniform1f(uStyle, 2);
            draw(star);
            glUniform1f(uStyle, 0);
        }
        float scale = min(3.68f / car.size[0], min(2.225f / car.size[1], 2.294f / car.size[2]));
        if (f.terrain == Fleet.SKY)
            scale = min(4f / car.size[0], min(2.8f / car.size[1], 3.98f / car.size[2]));
        float x = f.x * 3.6f;
        shadow(x, ground, 0, car.size[2] * scale * .736f, car.size[0] * scale * .727f);
        float bob = f.terrain == Fleet.SKY ? .485f + (float) sin(f.clock * 2.5) * .12f
                : f.terrain == Fleet.SEA   ? (float) sin(f.clock * 3.7) * .067f
                                           : .015f;
        position(x, ground + bob, 0);
        Matrix.rotateM(model, 0, -90 - f.lean * 11, 0, 1, 0);
        Matrix.rotateM(model, 0, f.lean * (f.terrain == Fleet.SKY ? 16 : 4.2f), 1, 0, 0);
        Matrix.scaleM(model, 0, scale, scale, scale);
        Matrix.translateM(model, 0, -car.mid[0], -car.mid[1] + car.size[1] * .5f, -car.mid[2]);
        vehicle(0, f.distance * 104, f.clock * 593);
    }

    @Override
    public void onDrawFrame(GL10 gl) {
        Frame f = frame;
        glClearColor(.42f, .793f, .966f, 1);
        glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
        if (f == null || fault)
            return;
        try {
            int modelKey = f.vehicle * 10 + f.swatch;
            if (current != modelKey) {
                if (car != null)
                    car.release();
                car = new Mesh(Vehicle.make(fleet[f.vehicle].repainted(f.swatch)));
                current = modelKey;
            }
            if (f.driving)
                drive(f);
            else
                display(f);
            int error = glGetError();
            if (error != 0 && error != lastError) {
                fault = true;
                Log.e(TAG, "OpenGL 错误 " + error);
                lastError = error;
            }
            if (presented != f.token) {
                presented = f.token;
                Runnable callback = onPresented;
                if (callback != null)
                    callback.run();
            }
        } catch (RuntimeException e) {
            fault = true;
            Log.e(TAG, "绘制场景失败", e);
        }
    }
}
