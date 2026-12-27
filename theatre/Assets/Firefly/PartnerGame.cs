using System;
using System.IO;

namespace Firefly
{
    public sealed class PartnerGame
    {
        readonly string order;
        public readonly string Mode;
        public int Progress {get;private set;}
        public int Goal => order.Length-(Mode=="relay"?1:0);
        public bool Solved => Progress==Goal;
        public int Source => Mode=="relay"?order[Progress]-'0':Progress==0?-1:order[Progress-1]-'0';
        public int Target => Solved?-1:order[Progress+(Mode=="relay"?1:0)]-'0';
        public int Level(int i)=>order[i]-'0';
        public PartnerGame(Act act)
        {
            Mode=act.play;
            order=act.order??"";
            bool pass=Mode=="relay";
            if(!act.Interlude || act.route!=0 || act.items?.Length!=(pass?1:3) ||
                Array.Exists(act.items,k=>!StoryToys.Exists(k)) || string.IsNullOrEmpty(act.caption) ||
                string.IsNullOrEmpty(act.line) || string.IsNullOrEmpty(act.guide) ||
                (pass && string.IsNullOrEmpty(act.assist)) || (order.Length!=3 && !(pass && order.Length==4)) ||
                !order.Contains("0") || !order.Contains("1") || !order.Contains("2"))Bad(act);
            for(int i=0;i<order.Length;i++)
                if(order[i]<'0' || order[i]>'2' || (i>0 && order[i-1]==order[i]))Bad(act);
        }
        static void Bad(Act act)=>throw new InvalidDataException("搭档接力顺序或道具有误 "+act.id);
        public bool Hit(int i)
        {
            if(Solved || i!=Target)return false;
            Progress++;
            return true;
        }
    }
}
