package cn.windfleet.island;

import static cn.windfleet.island.Level.*;
import static java.lang.Math.*;

import android.content.Context;
import android.graphics.*;
import android.os.Bundle;
import android.os.SystemClock;
import android.util.Log;
import android.view.*;
import android.view.accessibility.*;
import java.io.*;
import java.math.BigInteger;
import java.util.*;

/** 页面和输入的唯一入口。动画只在前台计时，游戏进度由 Board 与 Drive 持有。 */
final class Game extends View {
    static final int HOME_PAGE = 0, CAROUSEL = 1, CATEGORIES = 2, MAP_PAGE = 3, ARCADE = 4, ALBUM = 5,
                     INTRO = 6, GAME = 7, DRIVING = 8, WIN = 9;
    static final int PAUSED = 1, SETTINGS = 2;
    static final String TAG = "Windfleet";

    static final class Hit {
        final String key, label;
        final RectF area;

        Hit(String key, String label, RectF bounds) {
            this.key = key;
            this.label = label;
            area = bounds;
        }
    }

    final Fleet[] fleet;
    final Stage stage;
    final Audio audio;
    final Profile profile;
    final PlayScreen screen;
    final Map<String, String> phrases = new HashMap<>();
    final List<Hit> hits = new ArrayList<>();
    final Random random = new Random();
    private final VirtualControls virtual = new VirtualControls();
    int page = HOME_PAGE, overlay, arcadePage, categoryPage, albumPage, vehicle, fresh, lastPrize;
    int galleryOwner = HOME_PAGE, driveOwner = HOME_PAGE;
    BigInteger chart = BigInteger.ZERO;
    Board board;
    Drive drive;
    float w, h, scale = 1, safeL, safeT, safeR, safeB, time, elapsed, toastTime;
    boolean compact, touchedModel, painting;
    String toast = "", pressed = "";
    // -1 表示任务总览。演示只切换展品，不修改孩子选中的车或已经答过的轮次。
    int storyStep = -1;
    float storyTime;
    int drag = -1;
    float dragX, dragY;
    private int cutL, cutT, cutR, cutB, returnOverlay, sceneId, activePointer = -1;
    private float startX, startY, previousX, previousY, angle = 33, tilt = 18, action, roll, inertia;
    private float resultWait, resultGrace, saveClock;
    private boolean galleryTip, cardTip, driveTip, missionTip;
    private boolean suspended, focused = true, dragged, slid, modelDown, initialVoicePlayed;
    private long lastFrame;
    private String previousCell = "";

    private boolean isLive() {
        return page == GAME || page == INTRO || page == DRIVING;
    }

    Game(Context context, Fleet[] fleet, Stage surface) {
        super(context);
        this.fleet = fleet;
        stage = surface;
        profile = new Profile(context);
        vehicle = profile.car;
        audio = new Audio(context, profile);
        try (BufferedReader file = new BufferedReader(
                     new InputStreamReader(context.getAssets().open("phrases.txt"), "UTF-8"))) {
            for (String row; (row = file.readLine()) != null;) {
                int k = row.indexOf('|');
                if (k > 0)
                    phrases.put(row.substring(0, k), row.substring(k + 1));
            }
        } catch (IOException e) {
            throw new IllegalStateException(e);
        }
        screen = new PlayScreen(this);
        stage.setOnPresented(this::postInvalidateOnAnimation);
        setFocusable(true);
        setFocusableInTouchMode(true);
        setClickable(true);
        setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_YES);
        setWillNotDraw(false);
    }

    void safe(int l, int t, int r, int b) {
        cutL = l;
        cutT = t;
        cutR = r;
        cutB = b;
        resize(getWidth(), getHeight());
        invalidate();
    }

    private void resize(int width, int height) {
        if (width < 1 || height < 1)
            return;
        scale = min(width / 1080f, height / 800f);
        w = width / scale;
        h = height / scale;
        safeL = cutL / scale;
        safeR = cutR / scale;
        safeT = cutT / scale;
        safeB = cutB / scale;
        compact = height / getResources().getDisplayMetrics().density < 540;
        sceneId++;
    }

    @Override
    protected void onSizeChanged(int w, int h, int oldW, int oldH) {
        resize(w, h);
    }

    void hot(String key, String label, float x, float y, float width, float height) {
        hits.add(new Hit(key, label,
                new RectF(x - width * .5f, y - height * .5f, x + width * .5f, y + height * .5f)));
    }

    private String at(float x, float y) {
        float tap = 48 * getResources().getDisplayMetrics().density / scale;
        float best = Float.MAX_VALUE;
        String result = "";
        for (int i = hits.size() - 1; i >= 0; i--) {
            Hit hit = hits.get(i);
            RectF a = hit.area;
            if (a.contains(x, y))
                return hit.key;
            float dx = abs(x - a.centerX()), dy = abs(y - a.centerY());
            if (dx <= max(tap, a.width()) * .5f && dy <= max(tap, a.height()) * .5f && dx + dy < best) {
                result = hit.key;
                best = dx + dy;
            }
        }
        return result;
    }

    void focus(boolean value) {
        focused = value;
        if (!value && isLive() && overlay == 0)
            pause();
        if (!value) {
            audio.mute(true);
            cancelTouch();
        } else if (!suspended)
            audio.mute(false);
        lastFrame = 0;
        invalidate();
    }

    void suspend() {
        suspended = true;
        if (isLive() && overlay == 0)
            pause();
        checkpoint();
        profile.write();
        audio.mute(true);
        cancelTouch();
    }

    void resume() {
        // 后台可能重建 Surface。即便逻辑仍处于暂停，也提交冻结位置并同步第一帧。
        sceneId++;
        suspended = false;
        lastFrame = 0;
        audio.mute(!focused);
        invalidate();
    }

    void release() {
        removeCallbacks(voiceTip);
        stage.setOnPresented(null);
        suspended = true;
        audio.release();
        screen.clear();
    }

    private void cancelTouch() {
        pressed = "";
        activePointer = -1;
        drag = -1;
        modelDown = false;
    }

    private void page(int next) {
        removeCallbacks(voiceTip);
        audio.stop();
        audio.cancelMotion();
        audio.drive(-1);
        overlay = returnOverlay = 0;
        page = next;
        setKeepScreenOn(isLive() || next == CAROUSEL);
        elapsed = toastTime = resultWait = resultGrace = saveClock = 0;
        lastFrame = 0;
        sceneId++;
        cancelTouch();
        hits.clear();
        invalidate();
        if (next == DRIVING)
            audio.drive(drive.terrain);
        // 减少动效时静态页不再连续绘制，延迟提示仍需被唤醒。
        if (next == ALBUM || next == CATEGORIES || next == INTRO && storyStep < 0)
            postDelayed(voiceTip, next == INTRO ? 8100 : next == CATEGORIES ? 6100 : 5100);
        sendAccessibilityEvent(AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED);
        Log.i(TAG,
                "界面 " + next
                        + (isLive() && board != null
                                        ? " 玩法 " + board.level.mode + " 轮 " + board.level.round
                                        : ""));
    }

    private final Runnable voiceTip = this::idleTip;

    private void idleTip() {
        if (suspended || !focused || overlay != 0 || audio.speaking() || !profile.speech)
            return;
        if (page == ALBUM && !cardTip) {
            cardTip = true;
            audio.say("cards");
        } else if (page == CATEGORIES && !driveTip) {
            driveTip = true;
            audio.say("drive");
        } else if (page == INTRO && storyStep < 0 && !missionTip) {
            missionTip = true;
            audio.say("story");
        }
    }

    private void message(String s) {
        toast = s;
        toastTime = 1.9f;
        invalidate();
    }

    private void pause() {
        overlay = PAUSED;
        audio.cancelMotion();
        audio.drive(-1);
        audio.stop();
        checkpoint();
        cancelTouch();
        invalidate();
    }

    private void unpause() {
        overlay = 0;
        lastFrame = 0;
        if (page == DRIVING) {
            audio.drive(drive.terrain);
            if (resultWait == 0)
                audio.say("next");
        } else if ((page == GAME || page == INTRO) && resultWait == 0)
            speak();
        invalidate();
    }

    private void home() {
        page(HOME_PAGE);
    }

    private void gallery(int id, int owner) {
        galleryOwner = owner;
        painting = false;
        page(CAROUSEL);
        selectCar(id);
    }

    private void selectCar(int id) {
        vehicle = Math.floorMod(id, Fleet.COUNT);
        painting = false;
        profile.car = vehicle;
        profile.write();
        angle = 33;
        tilt = 18;
        action = inertia = roll = 0;
        sceneId++;
        audio.cancelMotion();
        audio.saySoon("name" + vehicle, 155);
        touchedModel = false;
        elapsed = 0;
    }

    private void action() {
        touchedModel = true;
        action = 2.05f;
        audio.demonstrate(vehicle);
    }

    private void tour(int owner, String cue) {
        driveOwner = owner;
        board = null;
        drive = new Drive(vehicle, 0, profile.difficulty, random.nextLong());
        page(DRIVING);
        audio.say(cue);
    }

    private void practice(int mode) {
        Level l = new Level(profile.free, mode, tier(profile.free, profile.difficulty), 0, true);
        newLevel(l, true);
    }

    private void map() {
        chart = profile.frontier.subtract(BigInteger.ONE).divide(SIX);
        page(MAP_PAGE);
        audio.say(chart.signum() == 0 ? "map" : "newroute");
    }

    private void campaign(BigInteger n) {
        if (n.compareTo(profile.frontier) > 0) {
            message("先完成第 " + Art.shortNum(profile.frontier) + " 关");
            return;
        }
        if (n.equals(profile.frontier) && restore())
            return;
        newLevel(new Level(n, modeFor(n), tier(n, profile.difficulty), 0, false), true);
    }

    private void newLevel(Level l, boolean introduction) {
        enterLevel(l, introduction ? "I" : "B", null);
    }

    /** 先完整读取关内进度再进入画面，避免把尚未恢复的空题面写回存档。 */
    private void enterLevel(Level l, String state, String progress) {
        storyStep = -1;
        board = new Board(l);
        drive = null;
        if (l.mode == RACE) {
            drive = new Drive(l.target, l.answer, l.difficulty, l.seed);
            if (progress != null)
                drive.load(progress);
            page(DRIVING);
        } else {
            if (progress != null)
                board.load(progress);
            if (l.mode == STORY && state.startsWith("I") && l.round == 0) {
                if (state.length() > 1) {
                    int step = Integer.parseInt(state.substring(1));
                    if (step >= 0 && step < l.sample.length)
                        storyStep = step;
                }
                page(INTRO);
            } else
                page(GAME);
        }
        if (drive != null ? drive.done() : board.finished) {
            finishRound();
            return;
        }
        speak();
        checkpoint();
    }

    private void checkpoint() {
        if (page == DRIVING && drive != null && drive.goal == 0 && drive.hits > profile.record) {
            profile.record = drive.hits;
            profile.write();
        }
        if (!isLive() || board == null)
            return;
        Level l = board.level;
        if (l.practice || !l.number.equals(profile.frontier))
            return;
        // 已答对的过渡帧仍可继续到下一题，避免恢复时重复领取奖励。
        String info = l.number + "|" + l.difficulty + "|" + l.round + "|"
                + (page == INTRO                  ? (storyStep < 0 ? "I" : "I" + storyStep)
                                : page == DRIVING ? "D"
                                                  : "B")
                + "|" + (page == DRIVING ? drive.save() : board.save());
        if (!profile.pending.equals(info)) {
            profile.pending = info;
            profile.write();
        }
    }

    private boolean restore() {
        if (profile.pending.isEmpty())
            return false;
        try {
            String[] q = profile.pending.split("[|]", -1);
            BigInteger key = new BigInteger(q[0]);
            if (!key.equals(profile.frontier))
                throw new IllegalArgumentException();
            Level l = new Level(key, modeFor(key), Integer.parseInt(q[1]), Integer.parseInt(q[2]), false);
            enterLevel(l, q[3], q[4]);
            return true;
        } catch (RuntimeException e) {
            Log.w(TAG, "旧关卡状态不兼容，保留已解锁进度", e);
            profile.pending = "";
            profile.write();
            return false;
        }
    }

    String prompt() {
        Level l = board.level;
        Fleet f = fleet[l.target];
        if (l.mode == LISTEN)
            return phrases.getOrDefault("find" + l.target, "找一找，" + f.name + "在哪里？");
        if (l.mode == HELP || l.mode == STORY)
            return phrases.getOrDefault("use" + l.target, "谁能" + f.purpose + "？");
        return HINTS[l.mode];
    }

    private void preview(int step) {
        Level l = board.level;
        if (step < -1 || step >= l.sample.length)
            return;
        storyStep = step;
        storyTime = 0;
        page(INTRO);
        speak();
        checkpoint();
    }

    private void beginMission() {
        storyStep = -1;
        page(GAME);
        speak();
        checkpoint();
    }

    private void speak() {
        if (page == INTRO) {
            storyTime = 0;
            if (storyStep < 0)
                audio.say("story" + board.level.story);
            else
                audio.demonstrate(board.level.sample[storyStep]);
            return;
        }
        if (page == DRIVING) {
            audio.say(drive.goal == 0 ? "tour" : "race");
            return;
        }
        if (board == null)
            return;
        Level l = board.level;
        String text = switch (l.mode) {
            case LISTEN -> "find" + l.target;
            case HELP, STORY -> "use" + l.target;
            case MEMORY -> board.preview > 0 ? "pairs" : "flip";
            default -> CUES[l.mode];
        };
        audio.say(text);
    }

    private void finishRound() {
        resultWait = 0;
        Level l = board.level;
        if (l.round + 1 < l.rounds) {
            newLevel(l.next(), false);
            return;
        }
        if (!l.practice && l.number.equals(profile.frontier))
            profile.pending = "";
        lastPrize = l.target;
        fresh = profile.reward(l, lastPrize);
        page(WIN);
        audio.fx("cheer");
        if (l.mode == RACE && fresh < 0)
            audio.saySoon("finish", 350);
        else
            audio.vary(fresh >= 0 ? "win" : "done");
    }

    private void restart() {
        if (board != null) {
            Level l = board.level;
            newLevel(new Level(l.number, l.mode, l.difficulty, 0, l.practice), true);
        } else {
            tour(driveOwner, "go");
        }
    }

    private void respond(int result) {
        switch (result) {
            case Board.IGNORED -> {
                return;
            }
            case Board.STARTED, Board.TURNED -> audio.fx("turn");
            case Board.WRONG -> {
                audio.fx("oops");
                if (board.level.mode != ROUTE)
                    audio.vary("again");
            }
            case Board.UNDONE -> audio.fx("press");
            case Board.CORRECT -> {
                audio.fx(board.level.mode == ROUTE ? "press" : "win");
                if (board.level.mode == MEMORY)
                    audio.vary("pair");
                else if (board.level.mode == ORDER || board.level.mode == PARK)
                    audio.saySoon("name" + board.level.choices[board.last], 145);
            }
            case Board.FINISHED -> {
                audio.fx("win");
                audio.praise(board.level.mode);
                resultWait = 1.28f;
                resultGrace = 1.25f;
            }
        }
        checkpoint();
        invalidate();
    }

    private void hint() {
        if (board == null || board.finished)
            return;
        if (board.level.mode == MEMORY && board.preview > 0) {
            board.preview = 0;
            speak();
        } else {
            board.idle = 30;
            if (board.level.mode == ROUTE)
                audio.say("guide");
            else
                audio.vary("hint");
        }
    }

    private void pageStep(int dir) {
        switch (page) {
            case INTRO -> {
                Level l = board.level;
                if (storyStep >= 0)
                    preview(Math.floorMod(storyStep + dir, l.sample.length));
                else if (l.practice) {
                    // 只在游乐场自由挑选任务。切换场景不会推进闯关、练习次数或奖励。
                    BigInteger next = l.number.add(BigInteger.valueOf(dir));
                    if (next.signum() <= 0)
                        next = DOZEN;
                    newLevel(new Level(next, STORY, l.difficulty, 0, true), true);
                }
            }
            case ARCADE -> arcadePage = Math.floorMod(arcadePage + dir, 2);
            case CATEGORIES -> categoryPage = Math.floorMod(categoryPage + dir, 2);
            case ALBUM -> albumPage = Math.floorMod(albumPage + dir, Fleet.GROUPS.length);
            case MAP_PAGE ->
                chart = chart.add(BigInteger.valueOf(dir))
                                .max(BigInteger.ZERO)
                                .min(profile.frontier.subtract(BigInteger.ONE).divide(SIX));
            default -> {
                return;
            }
        }
        elapsed = 0;
        audio.fx("swish");
    }

    private void changeLane(int d) {
        if (drive == null || overlay != 0 || drive.done())
            return;
        int old = drive.lane;
        drive.change(d);
        if (old != drive.lane)
            audio.fx("swish");
    }

    boolean key(int key) {
        if (key == KeyEvent.KEYCODE_DPAD_LEFT || key == KeyEvent.KEYCODE_DPAD_RIGHT) {
            if (overlay != 0)
                return false;
            int d = key == KeyEvent.KEYCODE_DPAD_LEFT ? -1 : 1;
            if (page == DRIVING)
                changeLane(d);
            else if (page == CAROUSEL)
                selectCar(vehicle + d);
            else
                pageStep(d);
            return true;
        }
        if (key == KeyEvent.KEYCODE_SPACE && isLive()) {
            if (overlay == PAUSED)
                unpause();
            else if (overlay == 0)
                pause();
            return true;
        }
        return false;
    }

    boolean back() {
        audio.fx("press");
        if (overlay == SETTINGS) {
            audio.stop();
            overlay = returnOverlay;
            profile.write();
            invalidate();
            return true;
        }
        if (overlay == PAUSED) {
            unpause();
            return true;
        }
        if (page == INTRO && storyStep >= 0) {
            preview(-1);
            return true;
        }
        if (page == CAROUSEL && painting) {
            audio.stop();
            painting = false;
            invalidate();
            return true;
        }
        if (isLive() && resultWait > 0) {
            finishRound();
            return true;
        }
        switch (page) {
            case HOME_PAGE -> {
                return false;
            }
            case CATEGORIES -> page(CAROUSEL);
            case CAROUSEL -> page(galleryOwner);
            case DRIVING, GAME, INTRO, WIN -> {
                checkpoint();
                profile.write();
                if (board == null)
                    page(driveOwner);
                else if (board.level.practice)
                    page(ARCADE);
                else
                    map();
            }
            default -> home();
        }
        return true;
    }

    private int suffix(String id, String prefix) {
        return Integer.parseInt(id.substring(prefix.length()));
    }

    void command(String key) {
        if (key.isEmpty())
            return;
        if (key.equals("back") || key.equals("close")) {
            back();
            return;
        }
        if (!key.startsWith("answer") && !key.startsWith("cell") && !key.startsWith("bay")
                && !key.startsWith("color") && !key.startsWith("sticker") && !key.equals("effects")
                && !key.equals("left") && !key.equals("right") && !key.equals("action"))
            audio.fx("press");
        switch (key) {
            case "settings" -> {
                audio.cancelMotion();
                returnOverlay = overlay;
                overlay = SETTINGS;
                audio.stop();
                toastTime = 0;
            }
            case "voice", "speech" -> {
                profile.speech = !profile.speech;
                audio.stop();
                if (profile.speech)
                    audio.say("vocal");
                profile.write();
            }
            case "effects" -> {
                profile.effects = !profile.effects;
                audio.effectsChanged();
                profile.write();
            }
            case "slow" -> {
                profile.slow = !profile.slow;
                profile.write();
            }
            case "show" -> gallery(profile.car, HOME_PAGE);
            case "groups" -> {
                categoryPage = vehicle / 48;
                page(CATEGORIES);
                audio.say("groups");
            }
            case "prevVehicle" -> selectCar(vehicle - 1);
            case "nextVehicle" -> selectCar(vehicle + 1);
            case "say", "about", "repeat" -> {
                if (!profile.speech) {
                    message("中文讲解已关闭，可在设置里打开");
                    break;
                }
                if (page == CAROUSEL) {
                    touchedModel = true;
                    audio.say(key.equals("say") ? "name" + vehicle : "about" + vehicle);
                } else if (resultWait <= 0)
                    speak();
            }
            case "action" -> action();
            case "paints" -> {
                painting = !painting;
                touchedModel = true;
                if (painting)
                    audio.say("paint");
                else
                    audio.stop();
            }
            case "paintDone" -> {
                audio.stop();
                painting = false;
                audio.fx("win");
            }
            case "tour" -> {
                vehicle = profile.car;
                tour(HOME_PAGE, "tour");
            }
            case "startDrive" -> tour(CAROUSEL, "tour");
            case "switchCar" -> {
                checkpoint();
                gallery(vehicle, HOME_PAGE);
            }
            case "album", "score" -> {
                albumPage = profile.lastSticker / 8;
                page(ALBUM);
                audio.say("stickers");
            }
            case "play" -> {
                arcadePage = 0;
                page(ARCADE);
                audio.say("play");
            }
            case "adventure" -> {
                if (!restore())
                    map();
            }
            case "current" -> {
                if (chart.equals(profile.frontier.subtract(BigInteger.ONE).divide(SIX)))
                    campaign(profile.frontier);
                else
                    map();
            }
            case "prev", "next" -> pageStep(key.equals("next") ? 1 : -1);
            case "pause" -> {
                pause();
                audio.saySoon("pause", 160);
            }
            case "continue" -> unpause();
            case "restart", "again" -> restart();
            case "quit" -> {
                checkpoint();
                profile.write();
                home();
            }
            case "begin" -> beginMission();
            case "watch" -> preview(0);
            case "ready" -> {
                board.preview = 0;
                speak();
            }
            case "hint" -> hint();
            case "undo" -> {
                board.backOne();
                checkpoint();
            }
            case "left", "right" -> changeLane(key.equals("left") ? -1 : 1);
            case "boost" -> drive.fast = !drive.fast;
            case "advance" -> {
                Level l = board.level;
                if (l.practice && l.mode == STORY)
                    newLevel(new Level(l.number.add(BigInteger.ONE), STORY,
                                     tier(profile.free, profile.difficulty), 0, true),
                            true);
                else if (l.practice)
                    practice(l.mode);
                else
                    campaign(l.number.add(BigInteger.ONE));
            }
            default -> {
                if (key.startsWith("game"))
                    practice(suffix(key, "game"));
                else if (key.startsWith("tier")) {
                    profile.difficulty = suffix(key, "tier");
                    profile.write();
                } else if (key.startsWith("color")) {
                    int swatch = suffix(key, "color");
                    profile.paints[vehicle] = swatch;
                    profile.write();
                    sceneId++;
                    audio.fx("paint");
                    audio.saySoon("color" + swatch, 165);
                } else if (key.startsWith("car"))
                    selectCar(suffix(key, "car"));
                else if (key.startsWith("group"))
                    gallery(Fleet.FEATURED[suffix(key, "group")], galleryOwner);
                else if (key.startsWith("node"))
                    campaign(chart.multiply(SIX).add(BigInteger.valueOf(1 + suffix(key, "node"))));
                else if (key.startsWith("sticker")) {
                    audio.fx("sticker");
                    gallery(suffix(key, "sticker"), ALBUM);
                }
                else if (key.startsWith("peek")) {
                    int id = suffix(key, "peek");
                    for (int i = 0; i < board.level.sample.length; i++)
                        if (board.level.sample[i] == id) {
                            preview(i);
                            break;
                        }
                } else if (key.startsWith("answer"))
                    respond(board.press(suffix(key, "answer")));
                else if (key.startsWith("cell"))
                    respond(board.press(suffix(key, "cell")));
                else if (key.startsWith("bay"))
                    respond(board.park(suffix(key, "bay")));
            }
        }
        invalidate();
    }

    private void touchDown(float x, float y) {
        startX = previousX = x;
        startY = previousY = y;
        dragged = slid = false;
        drag = -1;
        pressed = at(x, y);
        previousCell = pressed;
        modelDown = page == CAROUSEL && overlay == 0 && pressed.isEmpty() && y > h * .144f && y < h * .678f;
        if (modelDown)
            inertia = 0;
        if (page == GAME && overlay == 0 && board.level.mode == ROUTE && pressed.startsWith("cell")) {
            command(pressed);
        }
        invalidate();
    }

    private void touchMove(float x, float y) {
        float dx = x - startX, dy = y - startY;
        if (abs(dx) > 15 || abs(dy) > 15)
            dragged = true;
        if (overlay == 0 && dragged) {
            if (modelDown) {
                inertia = (x - previousX) * 16;
                angle += (x - previousX) * .38f;
                tilt = max(8, min(35, tilt + (y - previousY) * .114f));
                touchedModel = true;
            } else if (page == GAME && board.level.mode == PARK && pressed.startsWith("answer")) {
                if (drag < 0) {
                    drag = suffix(pressed, "answer");
                    if (board.chosen != drag)
                        board.press(drag);
                    audio.fx("turn");
                }
                dragX = x;
                dragY = y;
            } else if (page == GAME && board.level.mode == ROUTE && pressed.startsWith("cell")) {
                String key = at(x, y);
                if (key.startsWith("cell") && !key.equals(previousCell)) {
                    int n = suffix(key, "cell");
                    if (board.level.neighbor(board.car, n))
                        command(key);
                    previousCell = key;
                }
            } else if (page == DRIVING && !slid && abs(dx) > 56 && abs(dx) > abs(dy)) {
                changeLane(dx > 0 ? 1 : -1);
                slid = true;
            }
        }
        previousX = x;
        previousY = y;
        invalidate();
    }

    private void touchUp(float x, float y) {
        String key = at(x, y);
        String before = pressed;
        float dx = x - startX, dy = y - startY;
        boolean route =
                page == GAME && overlay == 0 && board.level.mode == ROUTE && before.startsWith("cell");
        if (modelDown && !dragged)
            action();
        else if (drag >= 0) {
            if (key.startsWith("bay"))
                command(key);
        } else if (overlay == 0 && dragged && abs(dx) > 110 && abs(dx) > abs(dy) * 1.5f
                && (page == ARCADE || page == ALBUM || page == CATEGORIES || page == MAP_PAGE
                        || page == INTRO))
            pageStep(dx > 0 ? -1 : 1);
        else if (!route && !slid && before.equals(key) && !before.isEmpty())
            command(before);
        else if (page == DRIVING && overlay == 0 && before.isEmpty() && !slid && !dragged)
            changeLane(x < .5f * w ? -1 : 1);
        cancelTouch();
        invalidate();
    }

    @Override
    public boolean onTouchEvent(MotionEvent e) {
        int act = e.getActionMasked(), i = e.getActionIndex();
        if (act == MotionEvent.ACTION_DOWN) {
            activePointer = e.getPointerId(i);
            touchDown(e.getX() / scale, e.getY() / scale);
            return true;
        }
        if (act == MotionEvent.ACTION_CANCEL) {
            cancelTouch();
            invalidate();
            return true;
        }
        int index = e.findPointerIndex(activePointer);
        if (index < 0)
            return true;
        float x = e.getX(index) / scale, y = e.getY(index) / scale;
        if (act == MotionEvent.ACTION_MOVE)
            touchMove(x, y);
        if ((act == MotionEvent.ACTION_UP || act == MotionEvent.ACTION_POINTER_UP)
                && e.getPointerId(i) == activePointer) {
            touchUp(x, y);
            performClick();
        }
        return true;
    }

    @Override
    public boolean performClick() {
        super.performClick();
        return true;
    }

    private void update(float dt) {
        time += dt;
        toastTime = max(0, toastTime - dt);
        if (overlay != 0)
            return;
        elapsed += dt;
        if (!initialVoicePlayed && elapsed > .24f) {
            if (page == HOME_PAGE)
                audio.say("home");
            initialVoicePlayed = true;
        }
        if (resultWait > 0) {
            resultWait -= dt;
            if (resultWait <= 0) {
                // 让最后一句表扬自然落音，解码异常也不会阻塞下一题。
                if (resultGrace > 0 && audio.speaking()) {
                    resultGrace -= dt;
                    resultWait = .001f;
                } else
                    finishRound();
            }
        } else if (page == GAME) {
            boolean hiding = board.preview > 0;
            // 自动翻面前讲完记忆提示；孩子主动点“准备好了”仍会立即翻面。
            if (!(hiding && board.preview <= dt && elapsed < 6.6f && audio.speaking()))
                board.tick(dt);
            if (hiding && board.preview == 0) {
                audio.fx("turn");
                audio.say("flip");
            }
        } else if (page == INTRO && storyStep >= 0 && (stageReady() || useCards())) {
            // 旁白长短不同，完整讲完才换车。长按按钮、切后台和暂停都不会跳过当前步骤。
            storyTime += dt;
            if (activePointer == -1 && storyTime >= 4.35f && (!audio.speaking() || storyTime >= 8)) {
                if (storyStep + 1 == board.level.sample.length)
                    beginMission();
                else
                    preview(storyStep + 1);
            }
        } else if (page == DRIVING && (stageReady() || useCards())) {
            audio.accelerate(drive.boost);
            if (drive.tick(dt)) {
                audio.fx("collect");
                if (drive.done())
                    resultWait = .79f;
            }
            saveClock += dt;
            if (saveClock > 2) {
                saveClock = 0;
                checkpoint();
            }
        } else if (page == CAROUSEL) {
            if (!galleryTip && !touchedModel && !painting && elapsed > 4.8f && !audio.speaking()
                    && activePointer < 0 && profile.speech) {
                galleryTip = true;
                audio.say("show");
            }
            action = max(0, action - dt);
            if (!modelDown) {
                angle += inertia * dt;
                inertia *= (float) exp(-dt * 6);
            }
            if (action > 0)
                roll += dt * 226;
        }
    }

    // 图形驱动报错或长时间交不出首帧时，也能看完讲解、换道和通关。
    boolean useCards() {
        return stage.fault || !stageReady() && elapsed > 2.5f;
    }

    boolean stageReady() {
        return stage.presented == sceneId && !stage.fault;
    }

    private void submit() {
        if (stage.fault)
            return;
        if (page == INTRO && storyStep >= 0) {
            int id = board.level.sample[storyStep];
            Stage.Frame f = new Stage.Frame(id, sceneId);
            float motion = profile.slow ? 0 : storyTime;
            f.clock = motion;
            f.angle = 33 + 8 * (float) sin(motion * 1.36);
            f.tilt = 17;
            f.spin = motion * 218;
            f.action = (float) (.5 - .5 * cos(motion * 2 * PI / 2.16));
            f.centerY = .391f;
            f.w = min(.67f, h / w);
            f.h = .502f;
            f.swatch = profile.paints[id];
            stage.submit(f);
        } else if (page == CAROUSEL) {
            Stage.Frame f = new Stage.Frame(vehicle, sceneId);
            f.angle = angle + (touchedModel || profile.slow ? 0 : 4 * (float) sin(elapsed * .927f));
            f.tilt = tilt;
            f.clock = profile.slow ? 0 : elapsed;
            f.spin = roll;
            f.action = action > 0 ? (float) (.5 - .5 * cos(action * 2 * PI / 2.05)) : 0;
            f.centerY = .405f;
            f.w = min(.689f, 1.048f * h / w);
            f.h = .537f;
            f.swatch = profile.paints[vehicle];
            stage.submit(f);
        } else if (page == DRIVING) {
            Stage.Frame f = new Stage.Frame(drive, sceneId);
            f.swatch = profile.paints[drive.vehicle];
            stage.submit(f);
        }
    }

    @Override
    protected void onDraw(Canvas c) {
        super.onDraw(c);
        long now = SystemClock.elapsedRealtimeNanos();
        float dt = lastFrame == 0 ? 0 : min(.055f, (now - lastFrame) / 1_000_000_000f);
        lastFrame = now;
        if (!suspended && focused)
            update(dt);
        if (overlay == 0 || !stageReady())
            submit();
        hits.clear();
        c.save();
        c.scale(scale, scale);
        screen.paint(c);
        c.restore();
        if (!suspended && focused) {
            if (overlay == 0
                    && (page == DRIVING || page == CAROUSEL || page == GAME
                            || page == INTRO && storyStep >= 0 || page == WIN && elapsed < 3))
                postInvalidateOnAnimation();
            else if (toastTime > 0 || overlay == 0 && (!profile.slow || !initialVoicePlayed))
                postInvalidateDelayed(38);
        }
    }

    /** 向系统公开实际按钮名称与位置，外接辅助功能也可操作绘制在画布上的按钮。 */
    @Override
    public AccessibilityNodeProvider getAccessibilityNodeProvider() {
        return virtual;
    }

    private final class VirtualControls extends AccessibilityNodeProvider {
        private int focusedId = -1;

        @Override
        public AccessibilityNodeInfo createAccessibilityNodeInfo(int id) {
            if (id == HOST_VIEW_ID) {
                AccessibilityNodeInfo info = AccessibilityNodeInfo.obtain(Game.this);
                onInitializeAccessibilityNodeInfo(info);
                for (int i = 0; i < hits.size(); i++) info.addChild(Game.this, i + 1);
                return info;
            }
            if (id <= 0 || id > hits.size())
                return null;
            Hit v = hits.get(id - 1);
            AccessibilityNodeInfo info = AccessibilityNodeInfo.obtain();
            info.setSource(Game.this, id);
            info.setParent(Game.this);
            info.setPackageName(getContext().getPackageName());
            info.setClassName("android.widget.Button");
            info.setContentDescription(v.label);
            info.setViewIdResourceName(getContext().getPackageName() + ":id/" + v.key);
            info.setEnabled(true);
            info.setClickable(true);
            info.setFocusable(true);
            info.setVisibleToUser(true);
            info.addAction(AccessibilityNodeInfo.ACTION_CLICK);
            info.setAccessibilityFocused(focusedId == id);
            info.addAction(focusedId == id ? AccessibilityNodeInfo.ACTION_CLEAR_ACCESSIBILITY_FOCUS
                                           : AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS);
            Rect bounds = new Rect(Math.round(v.area.left * scale), Math.round(v.area.top * scale),
                    Math.round(v.area.right * scale), Math.round(v.area.bottom * scale));
            info.setBoundsInParent(bounds);
            int[] loc = new int[2];
            getLocationOnScreen(loc);
            bounds.offset(loc[0], loc[1]);
            info.setBoundsInScreen(bounds);
            return info;
        }

        @Override
        public boolean performAction(int id, int action, Bundle args) {
            if (id <= 0 || id > hits.size())
                return false;
            if (action == AccessibilityNodeInfo.ACTION_CLICK) {
                command(hits.get(id - 1).key);
                return true;
            }
            if (action == AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS) {
                focusedId = id;
                return true;
            }
            if (action == AccessibilityNodeInfo.ACTION_CLEAR_ACCESSIBILITY_FOCUS) {
                focusedId = -1;
                return true;
            }
            return false;
        }
    }
}
