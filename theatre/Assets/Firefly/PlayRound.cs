using System;
using UnityEngine;

namespace Firefly
{
    // 不读取设备、时间、触点或声音。手机输入和编辑器逻辑核验共用这一层。
    public sealed class PlayRound
    {
        public readonly Act Act;
        public readonly StoryBoard Board;
        public readonly SpellGame Skill;
        public readonly PartnerGame Partner;
        public readonly bool Explore;
        public enum Answer { Idle, Again, Picked, Matched, Done }
        public bool Done => Board?.Solved ?? Skill?.Done ?? Partner?.Solved ?? false;
        public int Count => Board?.Size ?? Skill?.Count ?? (Partner != null ? 3 : 2);
        public int Goal => Board?.Goal ?? Skill?.Goal ?? Partner?.Goal ?? 1;
        public int Step => Board?.Progress ?? Skill?.Step ?? Partner?.Progress ?? 0;
        public int Picked => Board?.Picked ?? Skill?.Picked ?? -1;
        public bool Waiting => Board!=null && (Board.BetweenRounds || Board.Showing>=0);
        public string Mode => Skill?.Mode ?? Act.play;

        public PlayRound(Act act, bool explore, int route)
        {
            Act=act.Resolve(route);
            Explore=explore;
            if(StoryBoard.Supports(Act.play))Board=new StoryBoard(Act,explore);
            else if(Act.play=="spell")Skill=new SpellGame(Act,route-1);
            else if(Act.Interlude)Partner=new PartnerGame(Act);
            else if(Act.play!="answer" && Act.play!="award")
                throw new ArgumentException("不支持这一幕 "+act.play);
        }

        public void Settle()
        {
            if(Board==null)return;
            if(Board.BetweenRounds)Board.NextRound();
            if(Board.Showing>=0)Board.ClearPick();
        }

        public int Guide(float time) => Board?.Hint() ?? Skill?.Hint(time) ?? Partner?.Target ?? -1;

        public bool Visible(int i)
        {
            if(i<0 || i>=Count)return false;
            if(Board!=null)return Mode!="seek" || Board.Offered(i);
            return Skill?.Visible(i) ?? true;
        }

        public bool Placed(int i) => Board?.Fixed(i) ?? Skill?.Finished(i) ?? false;

        public Vector2 Center(int i)
        {
            if(Skill!=null)return Skill.Point(i);
            if(Count==6)return new Vector2(508+292*(i%3),i<3?323:569);
            if(Count==2)return new Vector2(565+470*i,434);
            return new Vector2(800+(i-1)*323,437);
        }

        public string Toy(int i, Chapter story)
        {
            if(Mode=="mosaic")return story.props[Board.Tile(i)];
            if(Mode=="scales")return Act.items[i];
            if(Mode=="relay")return i==Partner.Source?Act.items[0]:i==0?"leaf":i==1?"flower":"star";
            return Board!=null ? Act.items[Board.Tile(i)] : Act.items[i];
        }

        public Answer Select(int i,float time)
        {
            if(Done || Waiting || !Visible(i) || Placed(i))return Answer.Idle;
            if(Board!=null)
            {
                var r=Board.Hit(i);
                if (r==StoryBoard.Result.Ignore)return Answer.Idle;
                if (r==StoryBoard.Result.Wrong || r==StoryBoard.Result.Mismatch)return Answer.Again;
                if (r==StoryBoard.Result.Pick)return Answer.Picked;
            }
            else if(Skill!=null)
            {
                if(time<Skill.Signal || Skill.Picked==i)return Answer.Idle;
                if(!Skill.Hit(i,time))return Answer.Again;
                if(Skill.Picked>=0)return Answer.Picked;
            }
            else if(Partner!=null)
            {
                if(!Partner.Hit(i))return Answer.Again;
            }
            else return Answer.Idle;
            return Done ? Answer.Done : Answer.Matched;
        }
    }
}
