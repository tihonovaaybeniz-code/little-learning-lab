package org.littlelearninglab.echo;

import java.util.Arrays;

/** JVM 内存测试，假设备只产生确定性的测试方波或静音。 */
public final class EchoTurnCheck {
    private static int assertions;

    private static void require(boolean yes,String label) {
        assertions++;
        if (!yes) throw new AssertionError(label);
    }

    private static final class Mock implements EchoTurn.Audio {
        final EchoTurn turn=new EchoTurn(this);
        long time, ended;
        int opened, played, count, attempts;
        int stopAt=Integer.MAX_VALUE, failAt=Integer.MAX_VALUE, cancelAt=Integer.MAX_VALUE;
        int result=EchoTurn.UNAVAILABLE;
        boolean silent, idle, blocked, full, refused, badIo, writeError;
        boolean source, speaker;
        short[] ref;

        @Override public long now() { return time; }

        @Override public void waitFrame() {
            time+=10;
            if (time>=cancelAt) turn.cancel();
            if (time>=stopAt) turn.finish();
        }

        @Override public int check() {
            if (time>=failAt) return result;
            return EchoTurn.READY;
        }

        @Override public void openInput() {
            require(!source && !speaker,"不可同时录放");
            opened++;
            source=true;
            if (refused) throw new SecurityException();
        }

        @Override public int read(short[] target,int pos,int max) {
            require(source && !speaker,"只在收音阶段读入");
            require(turn.remaining()<=4000 && turn.remaining()>0,"剩余时长有界");
            ref=target;
            attempts++;
            if (badIo) return -1;
            if (idle) return 0;
            int n=full ? max : Math.min(max,EchoTurn.RATE/100);
            for (int i=0;i<n;i++) target[pos+i]=(short)(silent ? 0 : ((i&1)!=0 ? 320 : -320));
            return n;
        }

        @Override public void closeInput() {
            if (source) ended=time;
            source=false;
        }
        @Override public void openOutput(short[] data,int n) {
            require(!source && !speaker,"麦克风在回放前已关闭");
            require(n>0 && n<=EchoTurn.LIMIT,"回听时长有界");
            count=n;
            played++;
            speaker=true;
            if (writeError) throw new IllegalStateException();
        }
        @Override public boolean hasPlayed(int n) {
            require(!source && speaker,"回听阶段关闭输入");
            return !blocked && n==count && (time-ended)*EchoTurn.RATE>=1000L*n;
        }
        @Override public void closeOutput() { speaker=false; }

        void expect(int status,int output,String caseName) {
            turn.run();
            require(turn.state()==status,caseName);
            require(played==output,caseName+" 回放");
            require(!source && !speaker,caseName+" 释放资源");
            if (ref!=null) require(Arrays.equals(ref,new short[ref.length]),caseName+" 擦除内存");
            require(turn.remaining()==0,caseName+" 倒计时清零");
            require(time<=9100,caseName+" 不得无限等待");
        }
    }

    public static void main(String[] args) {
        Mock m=new Mock();
        m.expect(EchoTurn.READY,1,"最长自动回听");
        require(m.count==EchoTurn.LIMIT && m.ended<=EchoTurn.MAX_MS,"最大采样及时间");
        m=new Mock();m.stopAt=890;m.expect(EchoTurn.READY,1,"主动停止");
        require(m.ended==890 && m.count<EchoTurn.LIMIT,"提前停止");
        m=new Mock();m.full=true;m.expect(EchoTurn.READY,1,"硬件突发数据");
        m=new Mock();m.stopAt=80;m.expect(EchoTurn.QUIET,0,"误点");
        m=new Mock();m.silent=true;m.expect(EchoTurn.QUIET,0,"静音");
        m=new Mock();m.idle=true;m.expect(EchoTurn.QUIET,0,"无输入数据");
        m=new Mock();m.refused=true;m.expect(EchoTurn.DENIED,0,"权限被收回");
        m=new Mock();m.badIo=true;m.expect(EchoTurn.UNAVAILABLE,0,"输入失败");
        m=new Mock();m.writeError=true;m.expect(EchoTurn.UNAVAILABLE,1,"回放写入失败");
        m=new Mock();m.blocked=true;m.expect(EchoTurn.UNAVAILABLE,1,"回放超时");
        m=new Mock();m.turn.cancel();m.expect(EchoTurn.READY,0,"按键已取消");
        require(m.opened==0,"取消后不得再打开");
        m=new Mock();m.cancelAt=860;m.expect(EchoTurn.READY,0,"录音被取消");
        m=new Mock();m.cancelAt=4140;m.expect(EchoTurn.READY,1,"回放被取消");
        for (int when : new int[]{0,30,700,3240,4000,4470,6990}) {
            for (int code : new int[]{EchoTurn.DENIED,EchoTurn.UNAVAILABLE}) {
                m=new Mock();m.failAt=when;m.result=code;
                m.expect(code,when>=4000 ? 1 : 0,"中途静音、失焦、来电或撤销授权");
            }
        }
        System.out.println("合成 PCM 27 个场景，断言 "+assertions+"，失败 0");
    }
}
