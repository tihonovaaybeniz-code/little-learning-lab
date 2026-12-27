using System;
using System.IO;
using System.Linq;

namespace Firefly
{
    // 故事桌只管规则。画面、点击、拖放和编辑器验证都经过同一个状态机。
    public sealed class StoryBoard
    {
        public enum Result { Ignore, Wrong, Pick, Mismatch, Swap, Grow, Point }
        readonly bool[] fixedTiles=new bool[6];
        readonly int[] pieces=new int[6];
        readonly int[] warmth=new int[3];
        readonly string order, targets;
        public bool Exploration {get;}
        public bool LocationAssist => !Exploration;
        public int CandidateBudget => Exploration ? 4 : 2;

        // 找物每次给一张正确图和若干干扰图。不改变清单，牌位不移动。
        public bool Offered(int i)
        {
            if(i<0 || i>=Size)return false;
            if(Mode!="seek")return true;
            if(Solved || fixedTiles[i])return false;
            int answer=Hint();
            if(i==answer)return true;
            if(pieces[i]==Sample)return false; // 剩下的同款留给同一清单的下一步。
            int rank=0;
            for(int j=0;j<=i;j++)
                if(!fixedTiles[j] && pieces[j]!=Sample)rank++;
            return rank<CandidateBudget;
        }
        // 有明确清单时按样品逐个取物。未配置清单的旧题仍找齐第一种物件。
        public int Sample => string.IsNullOrEmpty(targets) || Solved ? 0 : targets[Progress]-'0';
        public readonly string Mode;
        public readonly int Goal, Size;
        public int Progress {get;private set;}
        public int Picked {get;private set;}=-1;
        public int Showing {get;private set;}=-1;
        public bool Solved => Progress==Goal;
        public bool Fixed(int i)=>fixedTiles[i];
        public int Tile(int i)=>pieces[i];
        public int Warmth(int i)=>warmth[i];
        public int Left {get;private set;}
        public int Right {get;private set;}

        public static bool Supports(string mode) => mode=="twins" || mode=="deliver" || mode=="score" ||
            mode=="bridge" || mode=="seek" || mode=="mosaic" || mode=="bloom" || mode=="scales";

        // 不靠操作提示猜配置；异常排列必须在出包前被拒绝。
        public StoryBoard(Act act,bool exploration=false)
        {
            Exploration=exploration;
            Mode=act.play;
            order=act.order??"";
            targets=act.targets;
            int count=act.items?.Length??0;
            bool Permutation(string pattern)=>new string(order.OrderBy(i=>i).ToArray())==pattern;
            int required=3;
            Size=3;
            Goal=3;
            bool valid;
            switch(Mode)
            {
                case "twins":
                    Size=6;
                    valid=Permutation("001122");
                    break;
                case "seek":
                    Size=6;
                    Goal=string.IsNullOrEmpty(targets)?order.Count(i=>i=='0'):targets.Length;
                    valid=order.Length==6 && Goal>=(string.IsNullOrEmpty(targets)?2:1) && Goal<=3 && order.Contains("1") && order.Contains("2") && order.All(i=>i>='0' && i<='2');
                    if(!string.IsNullOrEmpty(targets))
                        valid &= targets.All(t=>order.Count(i=>i==t)>=targets.Count(i=>i==t));
                    break;
                case "deliver":
                    Size=6;
                    valid=Permutation("012") && order!="012";
                    break;
                case "score":
                    Goal=order.Length;
                    valid=Goal>=3 && Goal<=6 && order.All(i=>i>='0' && i<='2') && order.Distinct().Count()==3;
                    break;
                case "bridge":
                    Size=Goal=6;
                    valid=Permutation("012345");
                    break;
                case "mosaic":
                    required=0;
                    valid=Permutation("012") && order!="012";
                    break;
                case "bloom":
                    valid=order.Length==0;
                    break;
                case "scales":
                    Size=2;
                    required=Goal=2;
                    valid=order.Length==4 && order.All(i=>i>='0' && i<='6');
                    for(int i=0;valid && i<4;i+=2)
                    {
                        int sum=order[i]+order[i+1]-2*'0';
                        valid=order[i]!=order[i+1] && sum>=4 && sum<=8 && sum%2==0;
                    }
                    break;
                default: throw new InvalidDataException("未知故事桌 "+Mode);
            }
            if(!valid || count!=required || count>0 && (act.items.Distinct().Count()!=count || act.items.Any(string.IsNullOrEmpty)))
                throw new InvalidDataException($"场次 {act.id} 的 {Mode} 物件或顺序有误：{order}");
            for(int i=0;i<Size;i++)
            {
                pieces[i]=i%3;
                if(Mode=="twins" || Mode=="seek" || Mode=="mosaic")pieces[i]=order[i]-'0';
                if(Mode=="deliver" && i>=3)pieces[i]=order[i-3]-'0';
                if(Mode=="bridge")pieces[i]=order.IndexOf((char)('0'+i))%3;
            }
            if(Mode=="scales")LoadPlates();
            if(Mode=="mosaic")CheckPicture();
        }

        void CheckPicture()
        {
            Progress=0;
            for(int i=0;i<3;i++)
            {
                fixedTiles[i]=pieces[i]==i;
                if(fixedTiles[i])Progress++;
            }
        }
        void LoadPlates()
        {
            Left=order[2*Progress]-'0';
            Right=order[2*Progress+1]-'0';
        }
        // 两轮之间先让孩子看到刚刚摆平的两盘，展示结束后才加载下一题。
        public bool BetweenRounds=>Mode=="scales" && !Solved && Left==Right;
        public void NextRound()
        {
            if(BetweenRounds)LoadPlates();
        }
        public void ClearPick()=>Picked=Showing=-1;

        // 只取一个当前可用的提示，即使切到后台、暂停或换尺寸也不改变题面。
        public int Hint()
        {
            if(Solved || BetweenRounds || Showing>=0)return -1;
            if(Mode=="score" || Mode=="bridge")return order[Progress]-'0';
            if(Mode=="scales")return Left>Right ? 0 : 1;
            if(Mode=="deliver" && Picked>=0)return pieces[Picked];
            if(Mode=="mosaic" && Picked>=0)return pieces[Picked];
            for(int i=Mode=="deliver"?3:0;i<Size;i++)
            {
                if(fixedTiles[i] || i==Picked)continue;
                if(Mode=="seek" && pieces[i]!=Sample)continue;
                if(Mode=="twins" && Picked>=0 && pieces[i]!=pieces[Picked])continue;
                return i;
            }
            return -1;
        }

        public Result Hit(int i)
        {
            if(!Offered(i) || Solved || BetweenRounds || Showing>=0 || fixedTiles[i])return Result.Ignore;
            switch(Mode)
            {
                case "twins":
                    if(i==Picked)return Result.Ignore;
                    if(Picked<0){Picked=i;return Result.Pick;}
                    if(pieces[Picked]!=pieces[i]){Showing=i;return Result.Mismatch;}
                    fixedTiles[Picked]=true;
                    ClearPick();
                    break;
                case "deliver":
                    if(i>=3){Picked=i;return Result.Pick;}
                    if(Picked<0 || pieces[Picked]!=i)return Result.Wrong;
                    fixedTiles[Picked]=true;
                    ClearPick();
                    break;
                case "mosaic":
                    if(Picked<0){Picked=i;return Result.Pick;}
                    if(i==Picked){ClearPick();return Result.Pick;}
                    int previous=Progress;
                    (pieces[i],pieces[Picked])=(pieces[Picked],pieces[i]);
                    ClearPick();
                    CheckPicture();
                    return Progress>previous?Result.Point:Result.Swap;
                case "bloom":
                    warmth[i]+=Exploration?1:3;
                    if(warmth[i]<3)return Result.Grow;
                    break;
                case "seek":
                    if(pieces[i]!=Sample)return Result.Wrong;
                    break;
                case "scales":
                    if(i!=Hint())return Result.Wrong;
                    Left+=i==0?-1:1;
                    Right+=i==0?1:-1;
                    if(Left!=Right)return Result.Swap;
                    Progress++;
                    return Result.Point;
                case "score":
                    if(i!=Hint())return Result.Wrong;
                    Progress++;
                    return Result.Point;
                case "bridge":
                    if(i!=Hint())return Result.Wrong;
                    break;
            }
            fixedTiles[i]=true;
            Progress++;
            return Result.Point;
        }
    }
}
