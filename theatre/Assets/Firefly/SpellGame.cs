using System;
using System.IO;
using System.Linq;
using UnityEngine;

namespace Firefly
{
    [Serializable] public sealed class SpellVariant
    {
        public string skill,line,caption,guide,order,outcome;
        public string[] items,options;
        public int[] points;
    }

    // 操作目标由题面和本次选择决定。提示、点按、拖动、长按和校验走同一判定。
    public sealed class SpellGame
    {
        readonly Act act;
        readonly string order;
        readonly int remembered;
        readonly int[] level=new int[6];
        readonly bool[] complete=new bool[6];
        public string Mode=>act.skill;
        public int Count=>act.items.Length;
        public int Goal {get;}
        public int Step {get;private set;}
        public int Picked {get;private set;}=-1;
        public int Last {get;private set;}=-1;
        public bool Done=>Step==Goal;
        public float Signal {get;private set;}
        public bool IsTransfer=>Mode=="pair" || Mode=="gather" || Mode=="split" || Mode=="catch";
        public bool IsPress=>Mode=="warm" || Mode=="shrink" || Mode=="inflate";
        public int Index(int i)=>order[i]-'0';
        public bool Finished(int i)=>complete[i];
        public int Angle(int i)=>level[i];
        public bool Visible(int i)=>Mode=="peel"?i==Step:Mode=="track"?complete[i] || !Done && i==Index(Step):
            Mode!="lower" || !complete[i];

        public SpellGame(Act a,int restSlot)
        {
            act=a;order=a.order??"";
            remembered=Mathf.Clamp(restSlot,0,2);
            void Check(bool ok)
            {
                if(!ok)throw new InvalidDataException("动手任务配置错误 "+a.guide+" "+a.skill);
            }
            Check(a.play=="spell" && a.route==0 && a.items!=null && Count>=1 && Count<=6 &&
                a.options?.Length==Count && a.items.All(StoryToys.Exists) && a.options.All(s=>!string.IsNullOrWhiteSpace(s)) &&
                !string.IsNullOrEmpty(a.guide) && !string.IsNullOrEmpty(a.line) && !string.IsNullOrEmpty(a.caption) &&
                (string.IsNullOrEmpty(a.outcome) || StoryToys.Exists(a.outcome)));
            Check(order.All(d=>d>='0' && d<'0'+(Mode=="align"?3:Count)));
            Goal=order.Length;
            switch(Mode)
            {
                case "gather": case "split": case "catch":Check(Count>=2);Goal=Count-1;break;
                case "pair":Check(Count==4 && (order=="10" || order=="01"));break;
                case "choose": case "recall":Check(Count==3);Goal=1;break;
                case "pick": case "still":Check(Count==3 && Goal==1);break;
                case "tap":Check(Count==1 && order=="0");break;
                case "compare":Check(Count==6 && Goal==1 && Index(0)>=3);break;
                case "lower": case "peel":Check(Count==3 && order=="01");break;
                case "warm": case "shrink": case "inflate":Check(Count==1);Goal=3;break;
                case "release":case "wait":case "brake":
                    Check(Count==2 && (order=="01" || order=="10"));
                    if(Mode=="release")Signal=.65f;
                    break;
                case "align":
                    Check(Count==2 && Goal==2);level[0]=Index(0);level[1]=Index(1);
                    Goal=level[0]+level[1];Check(Goal>0);
                    complete[0]=level[0]==0;complete[1]=level[1]==0;break;
                case "track":Check(Count==4 && order=="0213");break;
                case "weave":Check(Count==3 && order=="0120");break;
                case "pass":Check(Count==3 && Goal==3 && order.Distinct().Count()==3);break;
                case "path":
                    Check(Goal>=3 && Goal<=Count && order.Distinct().Count()==Goal && a.points?.Length==Count*2);
                    for(int i=0;i<Count;i++)
                    {
                        var p=Point(i);
                        Check(p.x>=380 && p.x<=1220 && p.y>=275 && p.y<=650);
                        for(int j=0;j<i;j++)Check(Vector2.Distance(p,Point(j))>=175);
                    }
                    break;
                default:Check(false);break;
            }
        }

        public Vector2 Point(int i)
        {
            switch(Mode)
            {
                case "path":return new Vector2(act.points[i*2],act.points[i*2+1]);
                case "pair":return new Vector2(593+414*(i%2),i<2?590:335);
                case "compare":return new Vector2(503+297*(i%3),i<3?307:589);
                case "choose":case "recall":return new Vector2(800+(i-1)*304,i==1?298:542);
                case "gather":return i==Count-1?new Vector2(800,592):new Vector2(800+315*(i-(Count-2)*.5f),311);
                case "split":return new Vector2(i==2?800:476+i*648,i==2?574:360);
                case "catch":return new Vector2(580+i*440,315+261*i);
                case "lower":return new Vector2(800,284+176*i);
                case "peel":return new Vector2(800,434);
                case "track":return new Vector2(437+(i==2?1:i==1?2:i)*241,i==0?573:i==2?338:i==1?521:297);
                case "pick":return new Vector2(800+347*(i-1),act.items[i]=="flower" && i==Index(0)?525:413);
                case "weave":
                case "pass":return new Vector2(800+(i-1)*315,i==1?319:567);
                default:return new Vector2(800+347*(i-(Count-1)*.5f),443);
            }
        }

        public bool CanPick(int i)
        {
            if(i<0 || i>=Count || Done || complete[i])return false;
            switch(Mode)
            {
                case "split":return i==Count-1;
                case "pair":return i<Count/2;
                case "catch":case "gather":return i<Count-1;
                default:return false;
            }
        }
        public int Destination(int i)
        {
            if(!CanPick(i))return -1;
            if(Mode=="split")return complete[0]?1:0;
            return Mode=="pair"?Count/2+Index(i):Count-1;
        }
        public int Hint(float time)
        {
            if(Done || time<Signal)return -1;
            if(Picked>=0)return Destination(Picked);
            if(Mode=="recall")return remembered;
            if(Mode=="choose")return 1;
            if(IsPress)return 0;
            if(IsTransfer || Mode=="align" || Mode=="brake")
            {
                for(int i=0;i<Count;i++)if(IsTransfer?CanPick(i):!complete[i])return i;
                return -1;
            }
            return Index(Step);
        }
        // 沿路有必须绕开的实物，连划压到时停在上一个有效点。
        public bool Obstructed(Vector2 start,Vector2 end)
        {
            if(Mode!="path" || Count==Goal || Done)return false;
            var delta=end-start;
            var center=Point(Count-1);
            float t=Mathf.Clamp01(Vector2.Dot(center-start,delta)/Mathf.Max(.001f,delta.sqrMagnitude));
            return (center-start-delta*t).sqrMagnitude<72*72;
        }

        // 帧间移动只吃到依序穿过的节点，不能穿过障碍直接跳到终点。
        public int Sweep(Vector2 start,Vector2 end)
        {
            if(Mode!="path" || Done || Obstructed(start,end))return 0;
            var delta=end-start;
            if(delta.sqrMagnitude<1)return 0;
            int count=0;
            float last=0;
            for(int j=Step;j<Goal;j++)
            {
                var center=Point(Index(j));
                float t=Mathf.Clamp01(Vector2.Dot(center-start,delta)/delta.sqrMagnitude);
                if(t<last || (center-start-delta*t).sqrMagnitude>85*85)break;
                last=t;count++;
            }
            return count;
        }
        public void Unpick()=>Picked=-1;
        public bool Hit(int i,float time)
        {
            if(i<0 || i>=Count || Done || time<Signal || complete[i])return false;
            if(IsTransfer)
            {
                if(CanPick(i))
                {
                    if(i==Picked)return false;
                    Picked=i;return true;
                }
                if(Picked<0 || (Mode=="split"?i==Count-1:i!=Destination(Picked)))return false;
                if(Mode!="split")complete[Picked]=true;
                if(Mode=="split" || Mode=="pair")complete[i]=true;
                Picked=-1;
            }
            else if(Mode=="align")
            {
                complete[i]=--level[i]==0;
            }
            else if(IsPress)complete[i]=Step+1==Goal;
            else
            {
                if(Mode!="choose" && Mode!="brake" && i!=Hint(time))return false;
                complete[i]=Mode!="weave" || Step>0;
            }
            Step++;Last=i;
            if((Mode=="release" || Mode=="wait") && !Done)Signal=time+1.05f;
            return true;
        }
    }
}
